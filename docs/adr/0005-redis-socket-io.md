# 0005: Redis pentru timpul real intre pod-uri

## Contextul

Chatul si notificarile merg prin Socket.IO, care isi tine conexiunile in memoria procesului. Cu doua pod-uri, un mesaj trimis din primul nu ajunge la clientii celui de-al doilea.

## Decizia

Adaptorul Redis pentru Socket.IO (pub/sub) si sesiuni lipicioase in Traefik, prin cookie, ca un browser sa ramana pe acelasi pod.

## Alternativele

- **Un singur pod**: fara Redis, dar fiecare livrare si fiecare cadere ar opri site-ul.
- **Adaptorul PostgreSQL**: o piesa in minus, cu trafic de mesaje in plus pe baza.
- **Un serviciu extern de mesaje**: cost si date trimise in afara.

## Consecintele

- Redis nu tine date salvate, deci nu are disc si nici backup.
- Oprirea lui nu opreste site-ul (testat 3 minute): mesajele live raman doar in pod-ul lor.
- Redis nu are parola; o regula de retea lasa doar pod-urile web sa ajunga la el.
