package com.zolmid.zolnit.models

import com.zolmid.zolnit.common.AccessControlMode
import com.google.gson.Gson
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * `SharedState` is written by Flutter into `FlutterSharedPreferences` and read back here, so the
 * JSON spelling of every field is a cross-language contract rather than an implementation detail.
 */
class SharedStateTest {
    private val gson = Gson()

    @Test
    fun `cold setup preserves signed profile handoff without rounding owner integers`() {
        val payload = """{"base":{"path":"/synthetic/profile","overlay":"rules: []"},"routing-lease":{"accountId":"qa","signedDeviceId":"fixture","signedSerial":9007199254740993,"signedIntent":18446744073709551614,"connectionDigest":"fixture-digest","renewalOverlay":"rules: []"},"routing-observation":true,"test-url":"https://example.test","selected-map":{}}"""
        val expected = gson.fromJson(payload, com.google.gson.JsonObject::class.java)
        val state = gson.fromJson("""{"setupParams":$payload}""", SharedState::class.java)
        val actual = gson.toJsonTree(state.setupParams).asJsonObject

        assertEquals(expected.get("base"), actual.get("base"))
        assertEquals(expected.get("routing-lease"), actual.get("routing-lease"))
        assertEquals(expected.get("routing-observation"), actual.get("routing-observation"))
    }

    @Test
    fun `setup params use the kebab-case spelling Flutter writes`() {
        val json = """{"test-url":"https://example.test/204","selected-map":{"GLOBAL":"auto"},"skip-cert-verify":true}"""

        val params = gson.fromJson(json, SetupParams::class.java)

        assertEquals("https://example.test/204", params.testUrl)
        assertEquals(mapOf("GLOBAL" to "auto"), params.selectedMap)
        assertTrue(params.skipCertVerify)
    }

    @Test
    fun `setup params serialize back to the same spelling`() {
        val encoded = gson.toJson(
            SetupParams(testUrl = "https://example.test", selectedMap = emptyMap()),
        )

        assertTrue(encoded.contains("\"test-url\""))
        assertTrue(encoded.contains("\"selected-map\""))
        assertTrue(encoded.contains("\"skip-cert-verify\""))
        assertTrue(!encoded.contains("testUrl"))
        assertTrue(!encoded.contains("selectedMap"))
    }

    @Test
    fun `a full payload round-trips including nested vpn options`() {
        val json = """
            {
              "startTip": "Starting",
              "stopTip": "Stopping",
              "currentProfileName": "Work",
              "stopText": "Halt",
              "onlyStatisticsProxy": true,
              "showStopAction": false,
              "vpnOptions": {
                "enable": true,
                "port": 7890,
                "ipv6": false,
                "dnsHijacking": true,
                "accessControlProps": {
                  "enable": true,
                  "mode": "rejectSelected",
                  "acceptList": ["a.b"],
                  "rejectList": ["c.d"]
                },
                "allowBypass": false,
                "systemProxy": true,
                "bypassDomain": ["example.test"],
                "stack": "gvisor",
                "routeAddress": ["0.0.0.0/0"]
              },
              "setupParams": {
                "test-url": "https://example.test/204",
                "selected-map": {"GLOBAL": "auto"}
              }
            }
        """.trimIndent()

        val state = gson.fromJson(json, SharedState::class.java)

        assertEquals("Starting", state.startTip)
        assertEquals("Work", state.currentProfileName)
        assertEquals(true, state.onlyStatisticsProxy)
        assertEquals(false, state.showStopAction)
        assertEquals(7890, state.vpnOptions?.port)
        assertEquals("gvisor", state.vpnOptions?.stack)
        assertEquals(
            AccessControlMode.REJECT_SELECTED,
            state.vpnOptions?.accessControlProps?.mode,
        )
        assertEquals(listOf("0.0.0.0/0"), state.vpnOptions?.routeAddress)
        assertEquals("https://example.test/204", state.setupParams?.testUrl)
    }

    @Test
    fun `the constructed default keeps every fallback Flutter relies on`() {
        val defaults = SharedState()

        assertEquals("ZolNit", defaults.currentProfileName)
        assertEquals("Stop", defaults.stopText)
        assertEquals(false, defaults.onlyStatisticsProxy)
        assertEquals(true, defaults.showStopAction)
        assertEquals(true, defaults.collapseQuickSettingsPanel)
        assertEquals(true, defaults.showQuickSettingsProfileName)
        assertEquals(false, defaults.networkSpeedNotification)
        assertNull(defaults.vpnOptions)
        assertNull(defaults.setupParams)
    }

    @Test
    fun `widget colors preserve unsigned ARGB and quick settings choices`() {
        val colors = """{"background":4294967295,"onBackground":4278190080,"onBackgroundVariant":4286611584,"primary":4284901115,"onPrimary":4294967295,"trackOff":4293124588,"thumbOff":4286011008}"""
        val json = """{"collapseQuickSettingsPanel":false,"showQuickSettingsProfileName":false,"networkSpeedNotification":true,"widgetTheme":{"themeMode":"dark","light":$colors,"dark":$colors}}"""

        val state = gson.fromJson(json, SharedState::class.java)
        val decoded = gson.fromJson(gson.toJson(state), SharedState::class.java)

        assertEquals(false, decoded.collapseQuickSettingsPanel)
        assertEquals(false, decoded.showQuickSettingsProfileName)
        assertEquals(true, decoded.networkSpeedNotification)
        assertEquals("dark", decoded.widgetTheme?.themeMode)
        assertEquals(4294967295L, decoded.widgetTheme?.dark?.background)
        assertEquals(4278190080L, decoded.widgetTheme?.light?.onBackground)
    }

    @Test
    fun `an empty document still yields the declared defaults`() {
        // Every SharedState parameter has a default, so Kotlin emits a no-arg constructor
        // that Gson uses instead of its Unsafe fallback. Losing a default on any one
        // parameter would silently turn the absent fields below into nulls.
        val state = gson.fromJson("{}", SharedState::class.java)

        assertNotNull(state)
        assertEquals("Starting VPN...", state.startTip)
        assertEquals("ZolNit", state.currentProfileName)
        assertNull(state.vpnOptions)
        assertNull(state.setupParams)
    }

    @Test
    fun `a partial document keeps defaults for the fields it omits`() {
        val state = gson.fromJson("""{"currentProfileName":"Work"}""", SharedState::class.java)

        assertEquals("Work", state.currentProfileName)
        assertEquals("Stop", state.stopText)
        assertEquals("Stopping VPN...", state.stopTip)
    }

    @Test
    fun `setup params have no defaults so absent fields decode as null`() {
        // SetupParams declares no default values, so Gson builds it through Unsafe and
        // leaves missing fields null despite the non-nullable Kotlin types.
        val params = gson.fromJson("{}", SetupParams::class.java)

        @Suppress("SENSELESS_COMPARISON")
        assertTrue(params.testUrl == null)

        @Suppress("SENSELESS_COMPARISON")
        assertTrue(params.selectedMap == null)
    }

    @Test
    fun `a null json document decodes to null so the caller can fall back`() {
        assertNull(gson.fromJson("null", SharedState::class.java))
        assertNull(gson.fromJson(null as String?, SharedState::class.java))
    }

    @Test
    fun `an access control payload without a matching mode decodes to null`() {
        val json = """
            {"vpnOptions":{"accessControlProps":{"mode":"unknownMode"}}}
        """.trimIndent()

        val state = gson.fromJson(json, SharedState::class.java)

        assertNull(state.vpnOptions?.accessControlProps?.mode)
    }
}
