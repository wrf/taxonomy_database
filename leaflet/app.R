# sra/leaflet/app.R
# make interactive map of SRA metagenomic samples
# created by WRF 2021-04-11
# last updated 2025-03-03
# last updated 2026-10-13 added 2025 categories

library(shiny)
library(leaflet)
library(dplyr)
library(DT)

VERSION="2026-10-13"

# current host of this file at:
# https://bitbucket.org/wrf/datasets/downloads/
#
#inputfilename = "~/git/taxonomy_database/data/NCBI_SRA_Metadata_Full_20220117.metagenomes_latlon-fixed.h100k.tab"
#inputfilename = "~/git/taxonomy_database/data/NCBI_SRA_Metadata_Full_20220117.metagenomes_latlon-fixed.tab.gz"
#inputfilename = "~/git/taxonomy_database/data/NCBI_SRA_Metadata_Full_20220117.metagenomes_latlon-fixed.Rds"
#inputfilename = "~/git/taxonomy_database/data/NCBI_SRA_Metadata_Full_20251216.sample_ext.metagenomes_latlon_fixed.tab"
inputfilename = "~/git/taxonomy_database/data/NCBI_SRA_Metadata_Full_20251216.sample_ext.metagenomes_latlon_fixed.Rds"
if (!file.exists(inputfilename)){
  print( paste("CANNOT FIND METAGENOME TABLE FILE:",inputfilename ) )
}

# v2 headers                 1              2               3             4          5              6           7
#                        8       9       10         11              12
#                          13         14               15        16
mgd_colunm_headers = c("sra_study_id", "sample_alias", "sra_sample_acc", "ncbi_id", "ncbi_category","latitude","longitude",
                       "year","month","day", "isolation_source", "location", 
                       "seq_type", "seq_source", "seq_selection", "category")
# keep these here for reference

print(paste("# Reading", inputfilename, Sys.time() ))
#metagenomedata = read.table(inputfilename, header=FALSE, sep="\t", stringsAsFactors=FALSE, col.names=mgd_colunm_headers )
#saveRDS(metagenomedata, file="~/git/taxonomy_database/data/NCBI_SRA_Metadata_Full_20251216.sample_ext.metagenomes_latlon_fixed.Rds")
metagenomedata = readRDS(file = inputfilename)
print(paste("# File contains", dim(metagenomedata)[1], "items with", dim(metagenomedata)[2], "columns", Sys.time() ))

metagenome_type = metagenomedata[["category"]]

# set up color categories
# for each metagenome type, grouping roughly semantically
# some exceptions are hard to define:
# invertebrate metagenome is defined as terrestrial (like insects), not aquatic (like cnidarians)
# marine sediment is earth category, not water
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

# determine colors for all points, based on the above groupings
print( "# Assigning colors to categories" )
colorvec = rep("#989898", length(metagenome_type))
colorvec[which(!is.na(match(metagenome_type, humancols)))] = "#bf04a7"
colorvec[which(!is.na(match(metagenome_type, gutscols)))] = "#ed9aea"
colorvec[which(!is.na(match(metagenome_type, miscbodycols)))] = "#bf04a7"
colorvec[which(!is.na(match(metagenome_type, mar_animalcols)))] = "#9354cf"
colorvec[which(!is.na(match(metagenome_type, ter_animalcols)))] = "#d10b0b"
colorvec[which(!is.na(match(metagenome_type, plantcols)))] = "#18d025"
colorvec[which(!is.na(match(metagenome_type, algaecols)))] = "#18d025"
colorvec[which(!is.na(match(metagenome_type, saltwatercols)))] = "#45c5f4"
colorvec[which(!is.na(match(metagenome_type, watercols)))] = "#45c5f4"
colorvec[which(!is.na(match(metagenome_type, earthcols)))] = "#8e8662"
colorvec[which(!is.na(match(metagenome_type, industcols)))] = "#7c4e0d"
colorvec[which(!is.na(match(metagenome_type, petrolcols)))] = "#7c4e0d"
colorvec[which(!is.na(match(metagenome_type, electriccols)))] = "#fed976"
# citycols stay gray
colorvec[which(!is.na(match(metagenome_type, aircols)))] = "#6cbd96"
colorvec[which(!is.na(match(metagenome_type, microbecols)))] = "#de851b"
colorvec[which(!is.na(match(metagenome_type, foodcols)))] = "#de851b"
# plasticcols stay gray
# synthcols stay gray
# unclass stay gray
#colorvec_trans = paste0(colorvec,"44") # transparency is handled by leaflet


# establish some values for downstream processing
# check that all categories above include all metagenome types found in the table
all_categories = c(humancols, gutscols, miscbodycols, mar_animalcols, ter_animalcols, plantcols, algaecols, saltwatercols, watercols, earthcols, industcols, petrolcols, electriccols, citycols, aircols, microbecols, foodcols, plasticcols, synthcols, unclasscols)
metagenome_cat_table = table(metagenome_type)
not_found_categories = is.na( match( names(metagenome_cat_table), all_categories ) )
new_categories = names(metagenome_cat_table)[not_found_categories]
if (length(new_categories) > 0){new_categories} # print any new categories

# get number of items per category
all_categories_list = list(humancols, gutscols, miscbodycols, mar_animalcols, ter_animalcols, plantcols, algaecols, saltwatercols, watercols, earthcols, industcols, petrolcols, electriccols, citycols, aircols, microbecols, foodcols, plasticcols, synthcols, unclasscols)
items_per_cat = unlist(lapply(all_categories_list,length))
# assign numbers for each category to all metagenomes
all_cat_numerical_values = rep( seq(1,length(all_categories_list),1), items_per_cat)
#metagenome_type_code = all_cat_numerical_values[match(metagenome_type,all_categories)]
total_counts_per_cat = lapply( all_categories_list, 
                               function(x) {sum(metagenome_cat_table[match( x, names(metagenome_cat_table),nomatch = 0 )])} )
# plasticcols
# metagenome_cat_table[plasticcols]
# sum(metagenome_cat_table[match( plasticcols, names(metagenome_cat_table),nomatch = 0 )])


# display categories in UI as "Human (140979)"
cats1_choices = setNames( as.list(1:10), 
                          c(paste0("Human (", total_counts_per_cat[1], ")"),
                            paste0("Guts (", total_counts_per_cat[2], ")"),
                            paste0("Other body (", total_counts_per_cat[3], ")"),
                            paste0("Aquatic animals (", total_counts_per_cat[4], ")"),
                            paste0("Terrestrial animals (", total_counts_per_cat[5], ")"),
                            paste0("Plants, leaves, roots (", total_counts_per_cat[6], ")"),
                            paste0("Algae (", total_counts_per_cat[7], ")"),
                            paste0("Ocean waters (", total_counts_per_cat[8], ")"),
                            paste0("Fresh waters or ice (", total_counts_per_cat[9], ")"),
                            paste0("Earth (incl. sediment) (", total_counts_per_cat[10], ")")
                          )
)
cats2_choices = setNames( as.list(11:20), 
                          c(paste0("Industrial process (", total_counts_per_cat[11], ")"),
                            paste0("Oil and gas (", total_counts_per_cat[12], ")"),
                            paste0("Electrical process (", total_counts_per_cat[13], ")"),
                            paste0("City environment (", total_counts_per_cat[14], ")"),
                            paste0("Air (", total_counts_per_cat[15], ")"),
                            paste0("Microbial process (", total_counts_per_cat[16], ")"),
                            paste0("Food (", total_counts_per_cat[17], ")"),
                            paste0("Plastic (", total_counts_per_cat[18], ")"),
                            paste0("Synthetic (", total_counts_per_cat[19], ")"),
                            paste0("Unclassified (", total_counts_per_cat[20], ")")
                          )
)

print( paste( "# Building point popup labels", Sys.time() ) ) # unsure why this takes so long
# should end up looking like
# "<b><a href='https://www.ncbi.nlm.nih.gov/sra/SRS5092595' target='_blank'>SRS5092595</a></b>"
sra_expt_address_string = paste0("<b><a href='https://www.ncbi.nlm.nih.gov/sra/", 
                                 metagenomedata[["sra_sample_acc"]] ,"' target='_blank'>", 
                                 metagenomedata[["sra_sample_acc"]] , "</a></b>")
# should look like "2017-3-0"
sample_date_string = paste(metagenomedata[["year"]], metagenomedata[["month"]], 
                           metagenomedata[["day"]], sep="-")
sra_labels <- paste(sep = "<br/>",
                    sra_expt_address_string,
                    sample_date_string,
                    metagenomedata[["ncbi_category"]],
                    metagenomedata[["isolation_source"]],
                    metagenomedata[["location"]]
                    )

# add color vector and labels as columns
metagenomedata = cbind(metagenomedata, colorvec, sra_labels)

#
seq_lib_types = names(sort(table(metagenomedata[["seq_type"]]), decreasing=TRUE))
seq_lib_types_choices = c("All types", seq_lib_types )
#
seq_lib_sources = names(sort(table(metagenomedata[["seq_source"]]), decreasing=TRUE) )
seq_lib_sources_choices = c("All sources", seq_lib_sources )
#
seq_sel_methods = names(sort(table(metagenomedata[["seq_selection"]]), decreasing=TRUE))
seq_sel_methods_choices = c("All methods", seq_sel_methods )
#

print( paste( "# Starting user interface", Sys.time() ) )
# begin actual shiny code
ui <- fluidPage(

  titlePanel(paste0("NCBI SRA Metagenomic Samples v",VERSION), windowTitle = paste0("NCBI SRA Metagenomic Samples v",VERSION)),
  
  # Sidebar layout with input and output definitions ----
  verticalLayout(
    fluidRow( # this row contains all controls
      column(4,
             # https://github.com/leaflet-extras/leaflet-providers
             # https://openmaptiles.org/docs/website/leaflet/
             # as of 2024, this worked best
             # https://leaflet-extras.github.io/leaflet-providers/preview/
             radioButtons("tileset", h3("Map Tile Set"),
                          choices = list("Esri.WorldTopoMap (topography)" = providers$Esri.WorldTopoMap ,
                                         "Esri.WorldImagery (satellite)" = providers$Esri.WorldImagery ,
                                         "Esri.WorldTerrain" = providers$Esri.WorldTerrain ,
                                         "Esri.WorldShadedRelief" = providers$Esri.WorldShadedRelief ,
                                         "Esri.OceanBasemap" = providers$Esri.OceanBasemap ,
                                         "TonerLite (gray bg)" = providers$Stadia.StamenTonerLite )
                         ),
             h4("Overlay options for satellite view"),
             checkboxInput("lineoverlay", "Border overlay", value = FALSE),
             checkboxInput("nameoverlay", "Placename overlay", value = FALSE),
             sliderInput(inputId = "year",
                         label = "Year",
                         min = 1980,
                         max = 2025,
                         value = c(1990,2025),
                         sep=""
                         )
            ),

      column(3,
             checkboxGroupInput("cats1", 
                                h3("Metagenome categories"), 
                                choices = cats1_choices,
                                selected = 7
                                )
             ),
      column(2, 
             checkboxGroupInput("cats2", "",
                                choices = cats2_choices
                               ),
             selectInput("subMetaCatSelect", "Select subcategories:",
                         c("All"), selected=1)
             ),
      column(2, 
             selectInput("libtype", "Library Type (Amplicon, WGS, etc.)", 
                         choices = seq_lib_types_choices
                        ),
             selectInput("libsource", "Library Source (Metagenome, Metatxome, etc.)", 
                         choices = seq_lib_sources_choices
                        ),
             selectInput("libselection", "Library Selection (PCR, ChIP, RANDOM, etc.)", 
                         choices = seq_sel_methods_choices
                        )
             )
    ),

    # Main panel for displaying outputs, full width
    mainPanel(width=12,
      h3("Each point is a sample, click to display stats, Shift+click+drag to zoom"),
      leafletOutput(outputId = "worldMap", height=700),
      verbatimTextOutput(outputId = "debug"), 
      h3("Selected sub-categories:"),
      textOutput(outputId = "totalsamples"), 
      verbatimTextOutput(outputId = "catInfo"), 
      # verbatimTextOutput(outputId = "mapBounds"), 
      h3("Samples in current view, zoom to change or filter"),
      dataTableOutput("sampleInfo")
    #  
    ) # end mainPanel
    
  ) # end verticalLayout
) # end fluidPage

#
server <- function(input, output) {
  #output$debug <- renderText({ unlist(input$worldMap_bounds) })
  #output$debug <- renderText({  })
  
  # from tileset choice, specify provider tiles
  get_tileset_choice = reactive({
    input$tileset
  })
  
  # reactive function to get category choices and filter dataset
  get_selected_samples = reactive({
    user_selected_values = c( input$cats1, input$cats2 )
    cat_is_selected = !is.na(match(all_cat_numerical_values,user_selected_values))

    if (input$subMetaCatSelect == "All") {
      selected_cats = all_categories[cat_is_selected]
    } else {selected_cats = input$subMetaCatSelect}
    
    year_range = input$year[1]:input$year[2]
    if (input$libtype == "All types") {
      lib_type_selected = seq_lib_types
    } else {lib_type_selected = input$libtype}
    if (input$libsource == "All sources") {
      lib_source_selected = seq_lib_sources
    } else {lib_source_selected = input$libsource}
    if (input$libselection == "All methods") {
      lib_selection_selected = seq_sel_methods
    } else {lib_selection_selected = input$libselection}
    # actual filtering is here
    selected_samples = dplyr::filter(metagenomedata, category %in% selected_cats &
                                       year %in% year_range &
                                       seq_type %in% lib_type_selected &
                                       seq_source %in% lib_source_selected &
                                       seq_selection %in% lib_selection_selected )
  })
  
  # display total samples in categories selected
  output$totalsamples <- renderText({ paste("Total samples:", sum( table(get_selected_samples()$category) ) ) })
  # display table() of total samples per category
  output$catInfo <- renderPrint({ table(get_selected_samples()$category ) })
  
  # draw map
  output$worldMap <- renderLeaflet({
    leaflet( options=leafletOptions( minZoom=2, worldCopyJump=TRUE, preferCanvas=TRUE ) ) %>% 
      setView(lng=0, lat=35, zoom=4) %>% 
      addProviderTiles( get_tileset_choice() ) %>%
      addScaleBar("bottomright")
  })
  
  # observer for updated subselection of individual categories
  observe({
    user_selected_values = c( input$cats1, input$cats2 )
    cat_is_selected = !is.na(match(all_cat_numerical_values,user_selected_values))
    cat_options = c("All", all_categories[cat_is_selected] )
    # reset sub category options based on major checkbox groups
    updateSelectInput(session = getDefaultReactiveDomain(), 
                      "subMetaCatSelect",
                      label = "Select subcategories:",
                      choices = cat_options,
                      selected = 1
                     )
  }) # end observe
  
  # observer for categories of points
  observe({
    selected_samples = get_selected_samples()
    leafletProxy("worldMap", data=selected_samples) %>%
      addProviderTiles( get_tileset_choice() ) %>%
      clearMarkers() %>%
      addCircleMarkers(lng=selected_samples$longitude , lat=selected_samples$latitude ,
                       stroke=FALSE, fillOpacity=0.25,
                       fillColor= selected_samples$colorvec ,
                       popup = selected_samples$sra_labels
                       )
  }) # end observe

  # observer for border and road overlay
  observe({
    if ( input$lineoverlay==TRUE ) {
      leafletProxy("worldMap", data=NULL) %>%
        removeTiles(layerId="overlaylines") %>%
        addProviderTiles(providers$Stadia.StamenTonerLines, layerId="overlaylines",
                         options = providerTileOptions(opacity = 0.9) )
    } else {
      leafletProxy("worldMap", data=NULL) %>%
        removeTiles(layerId="overlaylines")
    }
  })
  # observer for place label overlay
  observe({
    if ( input$nameoverlay==TRUE ) {
      leafletProxy("worldMap", data=NULL) %>%
        removeTiles(layerId="overlaylabs") %>%
        addProviderTiles(providers$Stadia.StamenTonerLabels, layerId="overlaylabs",
                         options = providerTileOptions(opacity = 0.5) )
    } else {
      leafletProxy("worldMap", data=NULL) %>%
        removeTiles(layerId="overlaylabs")
    }
  })

  # create DataTable of samples that are on screen
  output$sampleInfo <- renderDataTable({
    selected_samples = get_selected_samples() %>%
      dplyr::filter( input$worldMap_bounds$north >= latitude &
                       latitude >= input$worldMap_bounds$south &
                       input$worldMap_bounds$east >= longitude &
                       longitude >= input$worldMap_bounds$west ) %>%
      dplyr::select( sra_study_id:sra_sample_acc,ncbi_category:seq_source )

    DT::datatable(selected_samples, options = list(lengthMenu = c(50,100,500), pageLength = 50))
  })
}

# Create Shiny app ----
shinyApp(ui = ui, server = server)

