package app.toque.web

import java.security.MessageDigest
import java.security.SecureRandom

/**
 * Appairage d'un téléphone : code à 6 chiffres affiché sur l'écran du robot → jeton aléatoire (gardé en mémoire).
 * 5 essais ratés par appareil toutes les 10 minutes, 20 au total (puis nouveau code) ; comparaison à temps constant.
 */
class Pairing(
    private val limiter: RateLimiter,
    private val clock: () -> Long = System::currentTimeMillis,
    private val random: SecureRandom = SecureRandom(),
) {
    sealed class Result {
        data class Paired(val token: String) : Result()
        object Wrong : Result()
        object Blocked : Result()
    }

    @Volatile var code: String = newCode()
        private set

    /** Appelé (sur le fil du serveur) quand le code change. */
    @Volatile var onCodeChanged: ((String) -> Unit)? = null

    private val tokens = LinkedHashSet<String>()
    private var fails = 0
    private var failsReset = 0L

    @Synchronized
    fun attempt(ip: String, given: Any?): Result {
        val now = clock()
        if (now > failsReset) { fails = 0; failsReset = now + WINDOW_MS }
        if (fails >= MAX_TOTAL || limiter.count("pair:$ip") >= MAX_PER_DEVICE) return Result.Blocked
        val text = (given as? String) ?: (given as? Number)?.toString() ?: ""
        val ok = text.length == DIGITS && text.all { it in '0'..'9' } &&
            MessageDigest.isEqual(text.toByteArray(Charsets.US_ASCII), code.toByteArray(Charsets.US_ASCII))
        if (!ok) {
            limiter.limited("pair:$ip", MAX_PER_DEVICE, WINDOW_MS)
            // salve de 20 échecs : nouveau code affiché sur le robot, la force brute ne converge plus
            if (++fails >= MAX_TOTAL) {
                code = newCode()
                onCodeChanged?.invoke(code)
            }
            return Result.Wrong
        }
        val bytes = ByteArray(24).also { random.nextBytes(it) }
        val token = bytes.joinToString("") { "%02x".format(it.toInt() and 0xff) }
        tokens += token
        while (tokens.size > MAX_TOKENS) tokens.remove(tokens.first())
        return Result.Paired(token)
    }

    /** « Authorization: Bearer <jeton> » d'un téléphone appairé. */
    @Synchronized
    fun authorized(header: String): Boolean {
        if (!header.startsWith("Bearer ")) return false
        val t = header.substring(7)
        return t.isNotEmpty() && t in tokens
    }

    /** Déconnecte tous les téléphones et change le code (arrêt du serveur). */
    @Synchronized
    fun reset() {
        tokens.clear()
        code = newCode()
        onCodeChanged?.invoke(code)
    }

    private fun newCode(): String = random.nextInt(1_000_000).toString().padStart(DIGITS, '0')

    companion object {
        /** 6 chiffres : environ 1 % de chances en une semaine de force brute au rythme permis, contre 63 % à 4 (audit de merme01). */
        const val DIGITS = 6
        const val MAX_PER_DEVICE = 5
        const val MAX_TOTAL = 10   // 10 échecs au total (toutes adresses) : nouveau code, la force brute ne converge pas
        const val WINDOW_MS = 600_000L
        const val MAX_TOKENS = 64
    }
}
