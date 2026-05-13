# ============================================================
# FAST NET WIFI - Script de paiement Monetbil pour MikroTik
# Copiez-collez ce script dans le terminal MikroTik (System > Scripts)
# ============================================================

# --- VARIABLES A CONFIGURER ---
:local monetbilService "PZIpSweYdE4e8BjM9LFbiUsHf77aGWIp"
:local hotspotServer "hotspot1"
:local voucherProfile "default"
:local voucherValidity "1d"

# --- CREER LES SCRIPTS ---

# 1. Script : monetbil-init - Initier un paiement
/system script add name=monetbil-init source={
    :local service "$monetbilService"
    :local phone [$hotspotUserInfo get phone]
    :local amount [$hotspotUserInfo get amount]
    
    :local json "{\"service\":\"$service\",\"phonenumber\":\"$phone\",\"amount\":$amount,\"country\":\"CD\",\"currency\":\"CDF\",\"locale\":\"fr\"}"
    
    :local response [/tool fetch url="https://api.monetbil.com/payment/v1/placePayment" http-method=post http-content-type="application/json" http-data=$json as-value output=user]
    
    :if ($response->"status" = "finished") do={
        :local transaction [/file get $response->"filename" contents]
        :set transaction [:deserialize json from $transaction]
        :global monetbilTransaction $transaction
    }
}

# 2. Script : monetbil-check - Verifier une transaction
/system script add name=monetbil-check source={
    :local transactionId [$hotspotUserInfo get transaction]
    :local json "{\"transaction\":\"$transactionId\"}"
    
    :local response [/tool fetch url="https://api.monetbil.com/payment/v1/checkPayment" http-method=post http-content-type="application/json" http-data=$json as-value output=user]
    
    :if ($response->"status" = "finished") do={
        :local result [/file get $response->"filename" contents]
        :set result [:deserialize json from $result]
        
        :if ($result->"success" = true and $result->"paid" = true) do={
            # Paiement confirme ! Creer le voucher
            :local username "VOUCHER-[:pick [/system clock get time] 0 8]"
            :local password [:pick [/system clock get time] 0 8]
            
            # Creer l'utilisateur hotspot
            /ip hotspot user add server=$hotspotServer name=$username password=$password profile=$voucherProfile limit-uptime=$voucherValidity comment="Monetbil-$transactionId"
            
            # Retourner le voucher
            :return ("{\"success\":true,\"username\":\"$username\",\"password\":\"$password\"}");
        } else={
            :return "{\"success\":false,\"paid\":false}";
        }
    }
}

# 3. Creer une page HTML de statut servie par le hotspot
/ip hotspot walled-garden ip add action=accept comment="Monetbil API" disabled=no dst-host=api.monetbil.com

:put "Scripts installes ! Configurez les variables si necessaire."
