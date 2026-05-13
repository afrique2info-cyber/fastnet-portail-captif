# ============================================================
# FAST NET WIFI - Script de paiement automatique
# 100% MikroTik - Aucun serveur externe necessaire
# ============================================================

# ========== VARIABLES A CONFIGURER ==========
:local monetbilService "PZIpSweYdE4e8BjM9LFbiUsHf77aGWIp"
:local hotspotServer "hotspot1"
:local userProfile "default"
# =============================================

# FONCTION : Initialiser un paiement
/system script add name=fastnet-pay source={
    :local phone $phone
    :local amount $amount
    :local json "{\\"service\\":\\"$monetbilService\\",\\"phonenumber\\":\\"$phone\\",\\"amount\\":$amount,\\"country\\":\\"CD\\",\\"currency\\":\\"CDF\\",\\"locale\\":\\"fr\\"}"
    :local resp [/tool fetch url="https://api.monetbil.com/payment/v1/placePayment" http-method=post http-content-type="application/json" http-data=$json as-value output=user]
    :if ($resp->"status" = "finished") do={
        :local f [/file find where name~"placePayment"]
        :foreach e in=$f do={
            :local c [/file get $e contents]
            :local r [:deserialize json from $c]
            :if ($r->"success" = true) do={
                :global fastnetTx
                :set fastnetTx [:toarray ($fastnetTx, [:totable {t=$r->"transaction"; p=$phone; a=$amount; s="pending"; n=0}])]
                :put ("{\\"success\\":true,\\"transaction\\":\\"$r->"transaction"\\",\\"ussd\\":\\"$r->"ussd_code"\\"}");
            }
        }
    }
}

# FONCTION : Verifier les transactions
/system script add name=fastnet-check source={
    :global fastnetTx
    :if ([:len $fastnetTx] = 0) do={ :return }
    :local newTx []
    :foreach tx in=$fastnetTx do={
        :local n ($tx->"n")
        :if ($n > 60) do={ :continue }
        :set n ($n + 1)
        :local json "{\\"transaction\\":\\"$($tx->"t")\\"}"
        :local resp [/tool fetch url="https://api.monetbil.com/payment/v1/checkPayment" http-method=post http-content-type="application/json" http-data=$json as-value output=user]
        :if ($resp->"status" = "finished") do={
            :local f [/file find where name~"checkPayment"]
            :foreach e in=$f do={
                :local c [/file get $e contents]
                :local r [:deserialize json from $c]
                :if ($r->"success" = true and $r->"paid" = true) do={
                    :local v "VN-[:pick [/system clock get time] 0 6]"
                    :local pw [:pick [/system clock get time] 3 9]
                    /ip hotspot user add server=$hotspotServer name=$v password=$pw profile=$userProfile comment=("MB-" . $($tx->"t"))
                    :log info ("FastNet: Voucher $v cree pour $($tx->"p")")
                    :set tx [:totable {t=$($tx->"t"); p=$($tx->"p"); a=$($tx->"a"); s="done"}]
                }
            }
        }
        :if ($tx->"s" != "done") do={ :set newTx ($newTx, [:totable {t=$($tx->"t"); p=$($tx->"p"); a=$($tx->"a"); s="pending"; n=$n}]) }
    }
    :set fastnetTx $newTx
}

# SCHEDULER verification
/system scheduler add name=fastnet-check-int interval=10s on-event="/system script run fastnet-check" start-time=startup

# WALLED GARDEN
/ip hotspot walled-garden ip
add action=accept comment="Monetbil API" disabled=no dst-host=api.monetbil.com

:put "FastNet WiFi - Installe !"
