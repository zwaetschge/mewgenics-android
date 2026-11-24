plugins { id("com.android.application") }

android {
    namespace = "ch.plum.mewgenics"
    compileSdk = 35
    ndkVersion = "27.3.13750724"   // the NDK tools/build_android_so.sh uses
    buildToolsVersion = "35.0.0"
    defaultConfig {
        applicationId = "ch.plum.mewgenics"
        minSdk = 29
        targetSdk = 35
        versionCode = 3
        versionName = "0.2.1"
        ndk { abiFilters += "arm64-v8a" }
    }
    // libmain.so (runtime + lifted game code) and libSDL3.so are prebuilt locally with the
    // NDK from the player's own Mewgenics.exe; see port/RECOMP_STATUS.md.
    packaging { jniLibs { useLegacyPackaging = true } }
    buildTypes {
        getByName("debug") { isDebuggable = true }
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}
