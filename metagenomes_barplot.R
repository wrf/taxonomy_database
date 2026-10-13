#!/usr/bin/env Rscript
# make barplot of common metagenome types
# v1 created by WRF 2019-09-16

args = commandArgs(trailingOnly=TRUE)

inputfile = args[1]
#inputfile = "~/git/misc-analyses/taxonomy_database/NCBI_SRA_Metadata_Full_20181203.metagenomes.tab"
#inputfile = "~/git/taxonomy_database/NCBI_SRA_Metadata_Full_20200924.metagenomes_ext.tab"
#inputfile = "~/git/taxonomy_database/NCBI_SRA_Metadata_Full_20210404.metagenomes.tab"
#inputfile = "~/git/taxonomy_database/NCBI_SRA_Metadata_Full_20220117.metagenomes.tab"
outputfile = gsub("([\\w/]+)\\....$","\\1.pdf",gsub(".gz$","",inputfile,perl=TRUE),perl=TRUE)

print(paste("Reading",inputfile,Sys.time()))
taxondata_raw = read.table(inputfile, header=FALSE, sep="\t")
print(paste("Done reading from file",Sys.time()))

# check for full table instead of just one column containing the metagenome categories
if ( ncol(taxondata_raw) > 1 ) {
	print(paste("Detected extended format, using column",ncol(taxondata_raw),Sys.time()))
}
taxondata = taxondata_raw[,ncol(taxondata_raw)]

# remove items that are None, as those have actual species
taxondata_filt = taxondata[taxondata!="None"]
taxondata_rename = sub(" metagenome", "", taxondata_filt)

metagenomes = sort(table(taxondata_rename),decreasing=FALSE)
#metagenomes

xmax = max(metagenomes)

num_meta = length(metagenomes)

# set up color categories
humancols = c("human", "human oral", "human nasopharyngeal", "human skin", "human vaginal", 
              "human reproductive system", "human lung", "human milk", "human blood", "human tracheal", 
              "human saliva", "human eye", "human bile", "human sputum", "human semen", "human skeleton", 
              "human urinary tract", "human brain","human viral", "human uterine")
gutscols = c("gut", "feces", "human gut", "human feces", "mouse gut", "rat gut", "bovine gut", "pig gut", 
             "sheep gut", "goat gut", "chicken gut", "insect gut", "fish gut", "invertebrate gut", 
             "shrimp gut", "termite gut", "bear gut", "bat gut", "canine gut", "rabbit gut", 
             "rumen", "rectal")
miscbodycols = c("skin", "lung", "stomach", "vaginal", "oral", "milk", "respiratory tract", 
                 "upper respiratory tract", "oral-nasopharyngeal", "urogenital", "reproductive system", 
                 "placenta", "urine", "eye", "blood", "liver", "internal organ", "semen", "urinary tract", 
                 "granuloma", "ear", "peritoneum", "sperm", "bile", "nervous system", "membrane" )
mar_animalcols = c("coral", "coral reef", "fish", "shark", "gill", "sponge", 
                   "crustacean", "pancrustacean", "crab", "mollusc", "oyster", 
                   "zooplankton", "marine plankton", "plankton", 
                   "cnidarian", "jellyfish", "hydrozoan", "sea anemone", 
                   "echinoderm", "starfish", "sea urchin", "sea cucumber",
                   "zebrafish", "sea squirt", "cetacean", "whale fall", "annelid", 
                   "ctenophore", 
                   "aquarium", "meiofauna", 
                   "gonad", "egg")
ter_animalcols = c("wildlife", "mammal", "primate", "mouse", "mouse skin", "mouse brain", 
                   "rat", "rodent", "shrew", 
                   "bat", "canine", "claw, hoof, horn  nail", 
                   "feline", "bovine", "ovine", "sheep", "pig", "horse", "musk", "marsupial", 
                   "koala", "frog", "amphibian", "bird", "snake", "insect", "insect nest", 
                   "bee", "honeybee", "bee bread", 
                   "wasp", "tick", "mite", "ant", "mosquito", "spider", "beetle", "termite", 
                   "termitarium", "invertebrate", "insect work", "nematode", "parasite", 
                   "whole organism", "nest")
plantcols = c("plant", "stemflow", 
              "rhizosphere", "root", "rhizoplane", "root associated fungus", "root nodule",
              "phyllosphere", "leaf", "leaf litter", "hyphosphere",
              "wood", "wood decay", "compost", "pollen", "seed", 
              "tobacco", "flower", "floral nectar", "tree", "moss", "phytotelma", "ant fungus garden", 
              "shoot", "psyllid", "termite fungus garden", "plant fiber", "straw", 
              "pitcher plant inquiline"  )
algaecols = c("algae", "dinoflagellate", "macroalgae", "seagrass", "phycosphere", "periphyton", 
              "phytoplankton", "photosynthetic picoeukaryotic", "symbiotic algae", 
              "algal bloom")
saltwatercols = c("seawater", "marine", "estuary", "hydrothermal vent", "cold seep")
watercols = c("water", "freshwater", "aquatic", "groundwater", "rock porewater", "aquifer", 
              "lake", "lake water", "soda lake", "salt lake", "hypersaline lake",
              "reservoir", "watershed", 
              "glacier lake", "glacier forefield", 
              "brine", "ice", "snow", "glacier", 
              "marsh", "salt marsh", "rice paddy", "mangrove", "bog", 
              "pond", "lagoon", "oasis", "riverine", "tidal flat", "wetland", 
              "hot springs", "sulfur spring", "cold spring", "saline spring", "saltern", "alkali spring",
              "permafrost", "anchialine")
earthcols = c("soil", "soil crust", "terrestrial", "rock", "sediment", "marine sediment", 
              "freshwater sediment", "alkali sediment", "subsurface", "sand", "beach sand", 
              "peat", "salt", "halite", "volcano", 
              "microbialite", "stromatolite", "biocrust", 
              "cave", "fossil", "mud", 
              "hypolithon", "clay", "karst", "bentonite", "ore", "moonmilk",
              "forest", "grassland")
industcols = c("wastewater", "bioreactor", "fermentation", "retting", "activated sludge", 
               "anaerobic digester", "sludge", "bioreactor sludge", "decomposition", 
               "biogas fermenter", "farm", "cow dung", "manure", "biofilter", "silage", "mine", 
               "mine drainage", "mine tailings", "tailings", "slag", "tin mine", 
               "landfill", "industrial waste", "solid waste", "leachate", "biochar", 
               "bioleaching", "biosolids", "poultry litter", "soda lime", 
               "activated carbon", "bioretention column", "desalination cell", 
               "drinking water", "salt mine", "salt pan", "fertilizer", "biofloc", 
               "ballast water", "interstitial water", 
               "aquaculture", "chemical production", 
               "pipeline", "runoff")
petrolcols = c("hydrocarbon", "oil", "crude oil", "oil field", "oil sands", "oil production facility", 
               "gas well", "fuel tank", "coal", "tar pit", "shale gas")
electriccols = c("microbial fuel cell", "bioanode", "biocathode", "electrolysis cell")
citycols = c("indoor", "dust", "urban", "hospital", "clinical", "surface", "money", 
             "steel", "metal", "iron", "masonry", "adhesive", 
             "factory", "concrete", "paper pulp", "painting", "parchment", 
             "HVAC", "air conditioner",
             "cosmetics", "medicine", "medical device", "clothing", "medical waste",
             "tomb wall", "tomb", "monument", "museum specimen", 
             "book", "power plant", "spacecraft" )
aircols = c("air", "aerosol", "outdoor", "cloud")
microbecols = c("biofilm", "biofouling", "fungus", "endophyte", "microbial mat", "mixed culture", "viral", 
                "symbiont", "epibiont", "lichen", "lichen crust", "aquatic viral", "phage",
                "prokaryotic", 
                "eukaryotic", "eukaryotic plankton", "ciliate", "eukaryotic soil", 
                "ecological", "ecologicals", 
                "endobiont", "oxygenic photogranule", 
                "microbial eukaryotic", "organismals", "microeukaryotic", "marine picoeukaryotic", 
                "microeukaryotic plankton", "marine eukaryotic", "microeukaryotic aquatic", 
                "eukaryotic aquatic", "bacterioplankton", "protist", "benthos protist")
foodcols = c("food", "food production", "food fermentation", "food waste", "hydroponics", 
             "honey", "wine", "probiotic", 
             "animal product", "dairy", "meat", "winery", "abattoir", "tannin", 
             "sugarcane bagasse", 
             "dietary supplements", "grain", "food contamination", "herbal medicine")
plasticcols = c("plastisphere", "plastic", "flotsam", "nutrient bag")
synthcols = c("synthetic", "simulated", "Winogradsky column")
unclasscols = c("metagenome", "metagenomes")


# take only top 100 out of 250 or so
top100 = metagenomes[(num_meta-99):num_meta]

# reassign colors, default is gray
colorvec = rep("#989898", length(top100))
colorvec[match(humancols, names(top100))] = "#bf04a7"
colorvec[match(gutscols, names(top100))] = "#ed9aea"
colorvec[match(miscbodycols, names(top100))] = "#bf04a7"
colorvec[match(mar_animalcols, names(top100))] = "#9354cf"
colorvec[match(ter_animalcols, names(top100))] = "#d10b0b"
colorvec[match(plantcols, names(top100))] = "#18d025"
colorvec[match(algaecols, names(top100))] = "#18d025"
colorvec[match(saltwatercols, names(top100))] = "#45c5f4"
colorvec[match(watercols, names(top100))] = "#45c5f4"
colorvec[match(earthcols, names(top100))] = "#8e8662"
colorvec[match(industcols, names(top100))] = "#7c4e0d"
colorvec[match(petrolcols, names(top100))] = "#7c4e0d"
colorvec[match(electriccols, names(top100))] = "#fed976"
# citycols stay gray
colorvec[match(aircols, names(top100))] = "#6cbd96"
colorvec[match(microbecols, names(top100))] = "#de851b"
colorvec[match(foodcols, names(top100))] = "#de851b"
# plasticcols stay gray
# synthcols stay gray


# check for new categories with each db iteration
all_categories = c(humancols, gutscols, miscbodycols, mar_animalcols, ter_animalcols, plantcols, algaecols, saltwatercols, watercols, earthcols, industcols, petrolcols, electriccols, citycols, aircols, microbecols, foodcols, plasticcols, synthcols, unclasscols)
not_found_categories = is.na( match( names(metagenomes), all_categories ) )
new_categories = names(metagenomes)[not_found_categories]
if (length(new_categories) > 0){new_categories}
# 2022, added categories
# "pitcher plant inquiline" "moonmilk" "ore" "goat gut" "marine picoeukaryotic" "eukaryotic aquatic"     
# "straw" "tomb" "phytoplankton" "peritoneum" "insect work" "protist" "microeukaryotic" "bacterioplankton"    
# 2025, added categories
# "adhesive", "air conditioner", "alkali spring", "cosmetics", "desalination cell", "masonry", 
# "animal product", "iron", "oxygenic photogranule", "slag", "tin mine", "stemflow", "sugarcane bagasse", 
# "sulfur spring", "food waste", "shark", "sperm", "bioretention column", "gonad", "medical waste", 
# "simulated", "pipeline", "microeukaryotic aquatic", "salt", "nest", "photosynthetic picoeukaryotic", 
# "bile", "lake", "monument", "metal", "membrane", "whale fall", "endobiont", "reservoir", "tannin", "abattoir", 
# "leachate", "microeukaryotic plankton", "biochar", "karst", "water", "mouse brain", "symbiotic algae", 
# "biofouling", "Winogradsky column", "phage", "glacier forefield", "grassland", "rectal", "medicine", 
# "bee bread", "bear gut", "clothing", "sea cucumber", "spacecraft", "microbialite", "root nodule", 
# "claw, hoof, horn  nail", "algal bloom", "marine eukaryotic", "winery", "hydroponics", "cnidarian", 
# "farm", "wildlife", "human uterine", "zooplankton", "forest", "meiofauna", "marsh", "benthos protist", 
# "plankton", "aquarium", "dairy", "rabbit gut", "rumen", "watershed", "meat", "tailings", "eukaryotic soil", 
# "mammal", "bat gut", "prokaryotic", "canine gut", "wood", "nervous system", "biocrust", "pancrustacean", "bee"

# break into two halves, for main and sub graphs
top50 = top100[51:100]
bottom50 = top100[1:50]

# draw graph
print(paste("Generating .pdf",outputfile))
pdf(file=outputfile, width=8, height=11)
par(mar=c(4,10,2,1.6))
bp1 = barplot(top50, horiz=TRUE, las=1, xlim=c(0,xmax), col=colorvec[51:100], main=inputfile, cex.lab=0.7, cex.axis=1.3)
mg_positions = top50/2
mg_positions[top50<xmax*0.1] = top50[top50<xmax*0.1]+xmax*0.05
text(mg_positions, bp1[,1], top50, cex=0.8) # draws numbers next to bars
text(xmax,bp1[1,1]-1, paste("Total:",sum(metagenomes)), cex=1.5, pos=2)

par(fig = c(grconvertX(c(xmax*0.6,xmax), from="user", to="ndc"), grconvertY(c(0,0.9)*max(bp1), from="user", to="ndc")), mar = c(0,0,0,0), new = TRUE)
bp2 = barplot(bottom50, horiz=TRUE, las=1, xlim=c(0,xmax/2), col=colorvec[1:50], cex.lab=0.6, axes=FALSE)
mg2_pos = bottom50
mg2_pos[mg2_pos>xmax/2] = mg2_pos[mg2_pos>xmax/2]/3
text(mg2_pos, bp2, bottom50, pos=4, cex=0.9) # draws numbers next to bars

dev.off()






#

