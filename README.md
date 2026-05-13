# FastNet WiFi - Portail Captif

Portail captif WiFi moderne avec paiement Mobile Money intégré (Monetbil).
Conçu pour MikroTik / Mikhmon.

## Fonctionnalités

- Design moderne : fond gradient, glassmorphism, animations, responsive
- Onglet Voucher : mode classique MikroTik préservé (compatible Mikhmon)
- Onglet Mobile Money : paiement via Monetbil (Orange Money, M-Pesa, Airtel Money)
- Offres internet : 24h (1.000 FC), 48h (2.000 FC), Semaine (5.000 FC), Mois (20.000 FC)
- Code USSD : affiche le code a composer sur le telephone
- Verification auto : statut de la transaction toutes les 10s

## Installation sur MikroTik

1. Copier `hotspot6/login.html` et `hotspot6/style.css` dans le dossier hotspot
2. Ajouter le walled garden :

```
/ip hotspot walled-garden ip
add action=accept comment="Monetbil API" disabled=no dst-host=api.monetbil.com
```

## Configuration

- Cle service Monetbil : chercher `service:` dans login.html
- Offres : modifier les cartes `.plan-card` dans login.html

## Credits

- Template original : Mikhmon (Laksamadi Guko)
- API Paiement : Monetbil
- Design : Dybet 360 Studio
