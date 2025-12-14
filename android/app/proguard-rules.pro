#############################
# BASIC REQUIRED KEEP RULES #
#############################

# Keep javax annotation classes (required by Okio & OkHttp)
-dontwarn javax.annotation.**
-keep class javax.annotation.** { *; }


#####################
# OKHTTP + OKIO FIX #
#####################
-dontwarn okhttp3.**
-keep class okhttp3.** { *; }

-dontwarn okio.**
-keep class okio.** { *; }


##############################
# KEEP GSON & TYPE TOKENS    #
# (Fixes "Missing type parameter")
##############################
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class com.google.gson.** { *; }
-keep class com.google.gson.internal.** { *; }

# Keep generic signatures
-keepattributes Signature
-keepattributes *Annotation*


############################################
# MOST IMPORTANT PART (Missing in your file)
# PDFTron tabs, models & utils using Gson
############################################
-keep class com.pdftron.pdf.utils.PdfViewCtrlTabsManager { *; }
-keep class com.pdftron.pdf.model.** { *; }
-keep class com.pdftron.pdf.controls.** { *; }


#########################
# CORE PDFTRON CLASSES  #
#########################
-keep class com.pdftron.** { *; }
-keep class com.pdftron.pdf.** { *; }
-keep class com.pdftron.common.** { *; }
-keep class com.pdftron.filters.** { *; }
-keep class com.pdftron.sdf.** { *; }


###############################
# FLUTTER PDFTRON PLUGIN CODE #
###############################
-keep class com.pdftron.pdftronflutter.** { *; }

