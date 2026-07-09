buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        classpath("com.android.tools.build:gradle:8.5.2")
        classpath("com.google.gms:google-services:4.4.2")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// ✅ Optional: Change build directory location (if really needed)
gradle.beforeProject {
        project ->
    val newBuildDir = File(rootDir, "../../build/${project.name}")
    project.buildDir = newBuildDir
}

// ✅ Clean task
tasks.register<Delete>("clean") {
    delete(rootProject.buildDir)
}
