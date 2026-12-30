package com.lumifx.lumifx

import java.security.MessageDigest
import java.security.cert.CertificateException
import java.security.cert.X509Certificate
import javax.net.ssl.SSLContext
import javax.net.ssl.X509TrustManager

/** The bridge's TLS as the app does it (BridgeCertificatePin in Dart). */
object BridgeTls {
    /** Trusts only the bridge [bridgeId] with the pinned certificate. */
    fun pinnedContext(fingerprint: String, bridgeId: String): SSLContext {
        val trust = object : X509TrustManager {
            override fun checkClientTrusted(chain: Array<X509Certificate>, authType: String) {
                throw CertificateException("Not a server")
            }

            override fun checkServerTrusted(chain: Array<X509Certificate>, authType: String) {
                val leaf = chain.firstOrNull() ?: throw CertificateException("No certificate")
                if (bridgeId.isNotEmpty() &&
                    !leaf.subjectX500Principal.name.lowercase().contains("cn=$bridgeId")
                ) {
                    throw CertificateException("Another device")
                }
                val digest = MessageDigest.getInstance("SHA-256").digest(leaf.encoded)
                    .joinToString("") { "%02x".format(it) }
                if (digest != fingerprint) throw CertificateException("Another certificate")
            }

            override fun getAcceptedIssuers(): Array<X509Certificate> = arrayOf()
        }
        return SSLContext.getInstance("TLS").apply { init(null, arrayOf(trust), null) }
    }
}
