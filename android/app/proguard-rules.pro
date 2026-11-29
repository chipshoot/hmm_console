# google_mlkit_text_recognition references the optional Chinese, Devanagari,
# Japanese and Korean recognisers. The app bundles Latin (receipts) and
# Chinese (business cards); R8 must not fail on the other missing classes.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
