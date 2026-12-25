package app.toque.core.io

import java.io.File
import java.io.FileOutputStream

/**
 * Fichiers de données qui survivent à une coupure de courant (sur ce robot, l'interrupteur est l'arrêt normal) :
 * écriture dans un temporaire synchronisé sur le disque, ancienne version gardée en `.bak`, et un fichier abîmé
 * n'est jamais lu comme vide puis réécrit : il est mis de côté et la sauvegarde est relue (audit de merme01).
 */
object SafeFile {
    fun bak(f: File) = File(f.parentFile, f.name + ".bak")

    fun write(f: File, text: String) {
        val tmp = File(f.parentFile, f.name + ".tmp")
        FileOutputStream(tmp).use { out ->
            out.write(text.toByteArray(Charsets.UTF_8))
            out.flush()
            out.fd.sync()
        }
        if (f.isFile) {
            val b = bak(f)
            b.delete()
            if (!f.renameTo(b)) f.delete()
        }
        if (!tmp.renameTo(f)) {
            // repli : copie (le .bak reste en place si elle échoue)
            f.writeText(text, Charsets.UTF_8)
            tmp.delete()
        }
    }

    /**
     * Lit [f] avec [parse]. Fichier absent (et pas de sauvegarde) : null. Fichier illisible : il est renommé en
     * `.abime-<date>` et la sauvegarde est lue à sa place ; si rien n'est lisible, une exception est levée pour que
     * l'appelant n'écrase pas les données par une liste vide.
     */
    fun <T> read(f: File, parse: (String) -> T): T? {
        var failure: Throwable? = null
        if (f.isFile) {
            try { return parse(f.readText(Charsets.UTF_8)) } catch (e: Throwable) {
                failure = e
                f.renameTo(File(f.parentFile, f.name + ".abime-" + System.currentTimeMillis()))
            }
        }
        val b = bak(f)
        if (b.isFile) {
            try {
                val v = parse(b.readText(Charsets.UTF_8))
                b.copyTo(f, overwrite = true)
                return v
            } catch (e: Throwable) { failure = failure ?: e }
        }
        if (failure != null) throw IllegalStateException("fichier illisible : ${f.name}", failure)
        return null
    }
}
