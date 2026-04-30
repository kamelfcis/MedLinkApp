// Flutter's Kotlin DSL template does not set ext.kotlin_version. Some plugins (e.g. share_plus)
// still read kotlin_version in Groovy build.gradle — set it before each subproject's build.gradle runs.
val kotlinVersionForLegacyPlugins = "2.2.20"

subprojects {
    beforeEvaluate {
        val ext = extensions.extraProperties
        if (!ext.has("kotlin_version")) {
            ext.set("kotlin_version", kotlinVersionForLegacyPlugins)
        }
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
