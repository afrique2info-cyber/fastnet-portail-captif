# ============================================================
# FAST NET WIFI - API pour le portail captif
# Ce script se configure via hotspot > Walled Garden pour permettre
# l'acces a l'API de verification et au portail dynamique
# ============================================================

# 1. Autoriser l'acces aux API Monetbil
/ip hotspot walled-garden ip
add action=accept comment="Monetbil API" disabled=no dst-host=api.monetbil.com

# 2. Creer un script pour initier le paiement (appele depuis la page HTML)
/system script
add name=fastnet-pay source={
    :local service "PZIpSweYdE4e8BjM9LFbiUsHf77aGWIp"
    :local phone \$1
    :local amount \$2
    :local json "{\\"service\\":\\"$service\\",\\"phonenumber\\":\\"$phone\\",\\"amount\\":$amount,\\"country\\":\\"CD\\",\\"currency\\":\\"CDF\\",\\"locale\\":\\"fr\\"}"
    
    :local response [/tool fetch url="https://api.monetbil.com/payment/v1/placePayment" http-method=post http-content-type="application/json" http-data=\$json as-value output=user]
    
    :if (\$response->"status" = "finished") do={
        :local transaction [/file get \$response->"filename" contents]
        :put \$transaction
    } else={
        :put "{\\"error\\":\\"echec\\"}";
    }
}

# 3. Creer un script pour verifier et creer le voucher
/system script
add name=fastnet-check source={
    :local transactionId \$1
    :local json "{\\"transaction\\":\\"$transactionId\\"}"
    :local response [/tool fetch url="https://api.monetbil.com/payment/v1/checkPayment" http-method=post http-content-type="application/json" http-data=\$json as-value output=user]
    
    :if (\$response->"status" = "finished") do={
        :local result [/file get \$response->"filename" contents]
        :if (\$result->"success" = true and \$result->"paid" = true) do={
            :local voucher "FASTNET-[:pick [/system clock get time] 8 14]"
            :local pass [:pick [/system clock get time] 0 6]
            
            # Creer l'utilisateur hotspot
            /ip hotspot user add server=hotspot1 name=\$voucher password=\$pass profile=default comment=("MB-" . \$transactionId)
            
            :put ("{\\"success\\":true,\\"voucher\\":\\"$voucher\\",\\"password\\":\\"$pass\\"}");
        } else={
            :put "{\\"success\\":false}";
        }
    } else={
        :put "{\\"error\\":\\"echec\\"}";
    }
}

:put "Scripts hotspot FastNet installes !"
