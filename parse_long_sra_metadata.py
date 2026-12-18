#!/usr/bin/env python3
#
# parse_sra_metadata.py v1 created by WRF 2018-04-24
# v1.3 2022-04-27  more verbose, some bug fixes
# v2.0 2026-06-26  change parser
# v2.1 2026-10-12 bug fixes
#

'''parse_long_sra_metadata.py v2.0  last modified 2026-06-26
   parses the SRA metadata tar.gz file, makes a 12-column text table

parse_long_sra_metadata.py NCBI_SRA_Metadata_Full_20251216.tar.gz > NCBI_SRA_Metadata_Full_20251216.sample_ext.tab 2> NCBI_SRA_Metadata_Full_20251216.sample_ext.log

   download SRA metadata from:
ftp://ftp.ncbi.nlm.nih.gov/sra/reports/Metadata/

   to generally view the .tar.gz
tar -tzf NCBI_SRA_Metadata_Full_20180402.tar.gz | more

   some folders do not have sample information
   this will print up to 100 warnings
   to inspect individual elements in the .tar.gz, use -zxf
tar -zxf NCBI_SRA_Metadata_Full_20190914.tar.gz SRA406976
tar -zxf NCBI_SRA_Metadata_Full_20210104.tar.gz ERS861219
'''

old_doc_info="""
   you can either unzip the .tar.gz file
   NOTE: the compression is probably about 97%, so a 4Gb .tar.gz will expand to 130Gb

mkdir 20210404_samples
tar -zxpf 20210404_samples/NCBI_SRA_Metadata_Full_20210404.tar.gz -C 20210404_samples/
parse_long_sra_metadata.py 20210404_samples/ > NCBI_SRA_Metadata_Full_20210404.sample_w_exp.tab 2> NCBI_SRA_Metadata_Full_20210404.sample_w_exp.log

   or directly parse the .tar.gz, this is still allowed
parse_long_sra_metadata.py NCBI_SRA_Metadata_Full_20191130.tar.gz >  NCBI_SRA_Metadata_Full_20191130.sample_ext.tab
   NOTE: parsing metadata can be slow due to the tar.gz size
   above run took between 6-30 days (as SRA increased 4x between 2018 and 2021)
"""


# for interactive Python debug:
debug='''
import tarfile
import xml.etree.ElementTree as ET
srafile = "NCBI_SRA_Metadata_Full_20210104.tar.gz"
metadata = tarfile.open(name=srafile, mode="r:gz")
member = metadata.next()
member.isdir()
samplename = "{0}/{0}.sample.xml".format(member.name)
sam_fex = metadata.extractfile(samplename)
xmltree = ET.fromstring(sam_fex.read())
xl = xmltree.getchildren()
sample = xl[0]
sl = sample.getchildren()
'''

debug2="""
import xml.etree.ElementTree as ET
member = "SRA694253"
samplename = "{0}/{0}.sample.xml".format(member)
xmltree = ET.fromstring(open(samplename,'r').read())
xl = xmltree.getchildren()
sample = xl[0]
sl = sample.getchildren()
sl[4].getchildren()[0].getchildren()[0].text
sl[4].getchildren()[0].getchildren()[1].text
"""

##############################

import sys
import os
import time
import tarfile
import subprocess
import resource
from glob import iglob
from collections import Counter
from lxml import etree

WARNMAX = 100

##############################

def open_tar_stream(path, use_pigz=True):
    """
    Open tar or tar.gz in streaming mode.

    For .tar.gz, pigz is used if available and requested.
    This avoids Python gzip becoming the main bottleneck.
    """
    if path.endswith(".gz") and use_pigz:
        try:
            proc = subprocess.Popen(
                ["pigz", "-dc", path],
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
            )
            tar = tarfile.open(fileobj=proc.stdout, mode="r|")
            #tar = tarfile.open(fileobj=proc.stdout, mode="r|", stream=True)
            return tar, proc
        except FileNotFoundError:
            pass

    mode = "r|gz" if path.endswith(".gz") else "r|"
    return tarfile.open(path, mode), None
    #return tarfile.open(path, mode, stream=True), None

##############################

def folder_from_member_name(name):
    return name.split("/", 1)[0]

##############################

def parse_experiment_xml(raw):
    wanted_tags = {  "LIBRARY_STRATEGY",   "LIBRARY_SOURCE",   "LIBRARY_SELECTION" }
    library_attrs = {}
    all_attributes = set()

    root = etree.fromstring(raw)
    for elem in root.iter():
        if elem.text and elem.text.strip():
            all_attributes.add(elem.tag)
            if elem.tag in wanted_tags:
                library_attrs[elem.tag] = elem.text.strip()
    return library_attrs, all_attributes


##############################

def parse_sample_xml(raw):
    root = etree.fromstring(raw)

    for sample in root:
        namedict = {}
        sampleattrs = {}

        samplealias = sample.attrib.get("alias", None)
        if samplealias is not None:
            samplealias = str(samplealias).replace("\t", " ")

        accession = sample.attrib.get("accession", None)

        for sinfo in sample:
            if sinfo.tag == "SAMPLE_NAME":
                for subinfo in sinfo:
                    namedict[subinfo.tag] = subinfo.text

            elif sinfo.tag == "SAMPLE_ATTRIBUTES":
                for subattr in sinfo:
                    children = list(subattr)

                    if len(children) > 1:
                        key = children[0].text
                        val = children[1].text
                        if key is not None:
                            sampleattrs[key] = val if val is not None else "NO_VALUE"

                    elif len(children) == 1:
                        key = children[0].text
                        if key is not None:
                            sampleattrs[key] = "NO_VALUE"

        yield samplealias, accession, namedict, sampleattrs

##############################

def write_output_row(
    out_handle,
    folder,
    samplealias,
    accession,
    namedict,
    sampleattrs,
    library_attrs,
):
    sample_columns = [
        folder,
        samplealias or "NA",
        accession or "NA",
        namedict.get("TAXON_ID", "NA"),
        namedict.get("SCIENTIFIC_NAME", "NA"),
        sampleattrs.get("lat_lon", "VOID"),
        sampleattrs.get("collection_date", "NA"),
        sampleattrs.get("isolation_source", "NA"),
        sampleattrs.get("geo_loc_name", "NA"),
    ]

    expt_columns = [
        library_attrs.get("LIBRARY_STRATEGY", "NA"),
        library_attrs.get("LIBRARY_SOURCE", "NA"),
        library_attrs.get("LIBRARY_SELECTION", "NA"),
    ]

    row = sample_columns + expt_columns
    row = [str(x).replace("\t", " ") if x is not None else "NA" for x in row]
    out_handle.write("\t".join(row) + "\n")

##############################

def process_folder(
    folder,
    sample_raw,
    experiment_raw,
    out_handle,
    err_handle,
    debug_counters,
    sample_attribute_counter,
    expt_attribute_counter,
):
    """Process one complete SRA metadata folder."""

    library_attrs = {}

    # Experiment XML
    if experiment_raw is None:
        debug_counters["noexptcounter"] += 1
    else:
        try:
            library_attrs, all_attributes = parse_experiment_xml(experiment_raw)
            debug_counters["exptcounter"] += 1
            expt_attribute_counter.update(all_attributes)

        except etree.XMLSyntaxError:
            debug_counters["broken_xml_counter"] += 1
            err_handle.write(  "WARNING: BROKEN EXPERIMENT XML {}\n".format(folder) )

    # Sample XML
    if sample_raw is None:
        debug_counters["nosamplecounter"] += 1
        if debug_counters["nosamplecounter"] < WARNMAX:
            err_handle.write(  "WARNING: CANNOT FIND SAMPLE XML {}\n".format(folder)  )
        elif debug_counters["nosamplecounter"] == WARNMAX:
            err_handle.write( "# {} WARNINGS, WILL NOT DISPLAY MORE\n".format(WARNMAX)  )
        return

    try:
        parsed_any_sample = False

        for samplealias, accession, namedict, sampleattrs in parse_sample_xml(sample_raw):
            parsed_any_sample = True

            debug_counters["samplecounter"] += 1
            sample_attribute_counter.update(sampleattrs.keys())

            if accession is None and samplealias is None:
                debug_counters["empty_sample_counter"] += 1
                continue

            try:
                write_output_row(
                    out_handle,
                    folder,
                    samplealias,
                    accession,
                    namedict,
                    sampleattrs,
                    library_attrs,
                )

            except UnicodeEncodeError:
                debug_counters["unicode_error_counter"] += 1
                err_handle.write( "WARNING: UNICODE ISSUE {}\n".format(accession) )

        if not parsed_any_sample:
            debug_counters["empty_sample_counter"] += 1

    except etree.XMLSyntaxError:
        debug_counters["broken_xml_counter"] += 1
        err_handle.write( "WARNING: BROKEN SAMPLE XML {}\n".format(folder)  )

##############################

def parse_tar_metadata(
    tar_path,
    out_handle,
    err_handle,
    debug_counters,
    sample_attribute_counter,
    expt_attribute_counter,
    use_pigz=True,
):
    tar, proc = open_tar_stream(tar_path, use_pigz=use_pigz)

    current_folder = None
    current_sample = None
    current_experiment = None


    for member in tar:

        debug_counters["membercounter"] += 1

        name = member.name.rstrip("/")
        folder = folder_from_member_name(name)

        # Detect folder change
        if folder != current_folder:

            # Process completed folder
            if current_folder is not None:
                process_folder(
                    current_folder,
                    current_sample,
                    current_experiment,
                    out_handle,
                    err_handle,
                    debug_counters,
                    sample_attribute_counter,
                    expt_attribute_counter,
                )

            # Initialize next folder
            current_folder = folder
            current_sample = None
            current_experiment = None

        # Count directories
        if member.isdir():
            debug_counters["foldercounter"] += 1

            if debug_counters["foldercounter"] % 100000 == 0:
                tar.members.clear()
                memory_mb = resource.getrusage( resource.RUSAGE_SELF  ).ru_maxrss / 1024
                err_handle.write( "# {} folders, {} samples, {} experiments, {} attributes  {}\n".format(
                    #"{} attributes, {} tar members cached, "
                    #"{:.1f} MB peak RAM  {}\n".format(
                        debug_counters["foldercounter"],
                        debug_counters["samplecounter"],
                        debug_counters["exptcounter"],
                        len(sample_attribute_counter),
                        #len(tar.members),
                        #memory_mb,
                        time.asctime(),
                    )
                )
            continue

        # Count non-regular entries
        if not member.isfile():
            debug_counters["nonfolders"] += 1
            debug_counters["lastnonfolder"] = name
            continue

        # Skip unrelated XML files
        if not (
            name.endswith(".sample.xml")
            or name.endswith(".experiment.xml")
        ):
            debug_counters["nonfolders"] += 1
            debug_counters["lastnonfolder"] = name
            continue

        # Read XML
        try:
            fh = tar.extractfile(member)

            if fh is None:
                continue

            raw = fh.read()

        except (OSError, EOFError, tarfile.TarError) as exc:
            err_handle.write(
                "WARNING: COULD NOT READ {}: {}\n".format(name, exc)
            )
            continue

        # Store only current folder's XML
        if name.endswith(".sample.xml"):
            current_sample = raw

        elif name.endswith(".experiment.xml"):
            current_experiment = raw

    # Process final folder
    if current_folder is not None:
        process_folder(
            current_folder,
            current_sample,
            current_experiment,
            out_handle,
            err_handle,
            debug_counters,
            sample_attribute_counter,
            expt_attribute_counter,
        )
    tar.close()
    if proc is not None:
        proc.stdout.close()
        proc.wait()

##############################

def parse_directory_metadata(metadata_dir, out_handle,  err_handle,  debug_counters,  sample_attribute_counter, expt_attribute_counter ):
    """
    Fallback mode for already-expanded metadata directories.

    This preserves the old behavior where the input can be either a tar/tar.gz
    file or an extracted directory.
    """
    for folder_path in iglob(os.path.join(metadata_dir, "*")):
        debug_counters["membercounter"] += 1

        if not os.path.isdir(folder_path):
            debug_counters["nonfolders"] += 1
            debug_counters["lastnonfolder"] = folder_path
            continue

        debug_counters["foldercounter"] += 1

        if debug_counters["foldercounter"] % 100000 == 0:
            err_handle.write( "# {} folders  {}\n".format( debug_counters["foldercounter"], time.asctime() ) )

        folder = os.path.basename(folder_path)

        experiment_xml = os.path.join(folder_path, f"{folder}.experiment.xml")
        sample_xml = os.path.join(folder_path, f"{folder}.sample.xml")

        library_attrs = {}

        if os.path.exists(experiment_xml):
            try:
                with open(experiment_xml, "rb") as fh:
                    library_attrs = parse_experiment_xml(fh.read())
                debug_counters["exptcounter"] += 1
                expt_attribute_counter.update(library_attrs.keys())
            except etree.XMLSyntaxError:
                debug_counters["broken_xml_counter"] += 1
                err_handle.write( "WARNING: BROKEN EXPERIMENT XML {}\n".format(experiment_xml) )
        else:
            debug_counters["noexptcounter"] += 1

        if not os.path.exists(sample_xml):
            debug_counters["nosamplecounter"] += 1

            if debug_counters["nosamplecounter"] < WARNMAX:
                err_handle.write( "WARNING: CANNOT FIND ITEM {}, {}, SKIPPING  {}\n".format( debug_counters["foldercounter"], sample_xml, time.asctime() ) )
            elif debug_counters["nosamplecounter"] == WARNMAX:
                err_handle.write( "# {} WARNINGS, WILL NOT DISPLAY MORE  {}\n".format(  WARNMAX, time.asctime() ) )
            continue

        try:
            with open(sample_xml, "rb") as fh:
                raw = fh.read()

            parsed_any_sample = False

            for samplealias, accession, namedict, sampleattrs in parse_sample_xml(raw):
                parsed_any_sample = True
                debug_counters["samplecounter"] += 1
                sample_attribute_counter.update(sampleattrs.keys())

                if accession is None and samplealias is None:
                    debug_counters["empty_sample_counter"] += 1
                    continue

                write_output_row(
                    out_handle,
                    folder,
                    samplealias,
                    accession,
                    namedict,
                    sampleattrs,
                    library_attrs,
                )

            if not parsed_any_sample:
                debug_counters["empty_sample_counter"] += 1

        except etree.XMLSyntaxError:
            debug_counters["broken_xml_counter"] += 1
            err_handle.write(  "WARNING: BROKEN SAMPLE XML {}\n".format(sample_xml) )

##############################

def report_counters( debug_counters, sample_attribute_counter, expt_attribute_counter, starttime, err_handle,):

    err_handle.write( "# Process completed in {:.1f} minutes\n".format( (time.time() - starttime) / 60 ) )
    err_handle.write( "# Found {} members with {} folders, for {} samples and {} experiments\n".format( debug_counters["membercounter"], debug_counters["foldercounter"], debug_counters["samplecounter"],  debug_counters["exptcounter"] ) )

    if debug_counters["nonfolders"]:
        err_handle.write( "# Found {} non-folder-files, last one was {}\n".format( debug_counters["nonfolders"],  debug_counters["lastnonfolder"] ) )

    if debug_counters["noexptcounter"]:
        err_handle.write( "# Could not find experimental details for {} folders\n".format(  debug_counters["noexptcounter"] ) )

    if debug_counters["nosamplecounter"]:
        err_handle.write("# Could not find samples for {} folders\n".format(  debug_counters["nosamplecounter"] ) )

    if debug_counters["broken_xml_counter"]:
        err_handle.write("# Samples or experiments with corrupted XML {}\n".format( debug_counters["broken_xml_counter"] ) )

    if debug_counters["empty_sample_counter"]:
        err_handle.write(  "# No attributes for {} samples\n".format( debug_counters["empty_sample_counter"] ) )

    if debug_counters["unicode_error_counter"]:
        err_handle.write( "# Unicode encoding problems for {} samples\n".format( debug_counters["unicode_error_counter"] ) )

    err_handle.write("### Common sample attributes included:\n")
    for k, v in sample_attribute_counter.items():
        try:
            err_handle.write("_SAMPLE_ATTR\t{}\t{}\n".format(k, v))
        except UnicodeEncodeError:
            err_handle.write( "_SAMPLE_ATTR\t{}\t{}\n".format(str(k).encode("utf-8"), v) )

    err_handle.write("### Common expt design attributes included:\n")
    for k, v in expt_attribute_counter.items():
        try:
            err_handle.write("_EXPT_ATTR\t{}\t{}\n".format(k, v))
        except UnicodeEncodeError:
            err_handle.write( "_EXPT_ATTR\t{}\t{}\n".format(str(k).encode("utf-8"), v) )


def main():
    if len(sys.argv) < 2:
        sys.stderr.write( __doc__ )
        sys.exit(1)

    starttime = time.time()
    sra_metadata_source = sys.argv[1]

    debug_counters = Counter()
    sample_attribute_counter = Counter()
    expt_attribute_counter = Counter()

    sys.stderr.write( "# parsing metadata from {}  {}\n".format( sra_metadata_source, time.asctime() ) )
    if os.path.isdir(sra_metadata_source):
        parse_directory_metadata(
            sra_metadata_source,
            sys.stdout,
            sys.stderr,
            debug_counters,
            sample_attribute_counter,
            expt_attribute_counter,
        )
    elif os.path.isfile(sra_metadata_source):
        parse_tar_metadata(
            sra_metadata_source,
            sys.stdout,
            sys.stderr,
            debug_counters,
            sample_attribute_counter,
            expt_attribute_counter,
            use_pigz=True,
        )
    else:
        sys.exit( "ERROR: cannot find file or folder {}".format(sra_metadata_source) )

    report_counters( debug_counters, sample_attribute_counter,  expt_attribute_counter, starttime, sys.stderr )


if __name__ == "__main__":
    main()
