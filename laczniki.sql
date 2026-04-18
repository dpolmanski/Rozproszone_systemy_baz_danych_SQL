

 --1. TWORZENIE ŁĄCZNIKA BAZODANOWEGO DO FILII (baza11b)
 

CREATE DATABASE LINK dblinkFilia
    CONNECT TO RBDk_ST10           
    IDENTIFIED BY start123        
    USING 'baza11b';           

 
 --2. WYŚWIETLENIE ZAWARTOŚCI TABELI KURSANCI Z FILII
 

SELECT * FROM kursanci@dblinkFilia;

 
-- 3. SYNONIMY PRYWATNE
-- Dla tabel z siedziby (baza11a) – wszystkich oprócz umowy
-- Dla tabel z filii (baza11b) – przez łącznik dblinkFilia
 

 -- Synonimy dla tabel z SIEDZIBY 
CREATE OR REPLACE SYNONYM wykladowcySiedziba  FOR wykladowcy;
CREATE OR REPLACE SYNONYM kursanciSiedziba    FOR kursanci;
CREATE OR REPLACE SYNONYM rodzajeSiedziba     FOR rodzaje;
CREATE OR REPLACE SYNONYM kursySiedziba       FOR kursy;

  --Synonimy dla tabel z FILII (przez łącznik) 
CREATE OR REPLACE SYNONYM wykladowcyFilia     FOR wykladowcy@dblinkFilia;
CREATE OR REPLACE SYNONYM kursanciFilia       FOR kursanci@dblinkFilia;
CREATE OR REPLACE SYNONYM rodzajeFilia        FOR rodzaje@dblinkFilia;
CREATE OR REPLACE SYNONYM kursyFilia          FOR kursy@dblinkFilia;

 
 --4. WIDOKI: kursanciAll i wykladowcyAll
 Imiona i nazwiska ze WSZYSTKICH baz (UNION usuwa duplikaty)
 

CREATE OR REPLACE VIEW kursanciAll AS
    SELECT imie, nazwisko FROM kursanciSiedziba
    UNION
    SELECT imie, nazwisko FROM kursanciFilia;

CREATE OR REPLACE VIEW wykladowcyAll AS
    SELECT imie, nazwisko FROM wykladowcySiedziba
    UNION
    SELECT imie, nazwisko FROM wykladowcyFilia;

 Sprawdzenie:
 SELECT * FROM kursanciAll;
 SELECT * FROM wykladowcyAll;

 
 5. WIDOK: kursyAll
 Nazwy kursów, prowadzący, liczba uczestników (z obu baz)
 Uwaga: tabela umowy przechowuje umowy dla OBU lokalizacji
        (siedziba = miasto 'BYDGOSZCZ', filia = 'SZCZECIN')
 

CREATE OR REPLACE VIEW kursyAll AS
     Kursy z siedziby
    SELECT
        r.nazwa                            AS nazwa_kursu,
        w.imie || ' ' || w.nazwisko        AS prowadzacy,
        COUNT(u.kursant_id)                AS liczba_uczestnikow
    FROM kursySiedziba    k
    JOIN rodzajeSiedziba  r  ON k.rodzaj_id     = r.rodzaj_id
    JOIN wykladowcySiedziba w ON k.wykladowca_id = w.wykladowca_id
    LEFT JOIN umowy        u  ON k.kurs_id       = u.kurs_id
    GROUP BY r.nazwa, w.imie, w.nazwisko
    UNION
     Kursy z filii (umowy filii też są w tabeli umowy siedziby)
    SELECT
        r.nazwa                            AS nazwa_kursu,
        w.imie || ' ' || w.nazwisko        AS prowadzacy,
        COUNT(u.kursant_id)                AS liczba_uczestnikow
    FROM kursyFilia       k
    JOIN rodzajeFilia     r  ON k.rodzaj_id     = r.rodzaj_id
    JOIN wykladowcyFilia  w  ON k.wykladowca_id = w.wykladowca_id
    LEFT JOIN umowy        u  ON k.kurs_id       = u.kurs_id
    GROUP BY r.nazwa, w.imie, w.nazwisko;

 Sprawdzenie:
 SELECT * FROM kursyAll;

 
 6. PRZYCHÓD ze wszystkich aktualnych kursów
 Przychód = cena_kursu * liczba_uczestników (dla każdego kursu)
 

SELECT
    SUM(przychod) AS laczny_przychod
FROM (
     Przychód z kursów siedziby
    SELECT
        r.cena * COUNT(u.kursant_id) AS przychod
    FROM kursySiedziba    k
    JOIN rodzajeSiedziba  r ON k.rodzaj_id = r.rodzaj_id
    JOIN umowy            u ON k.kurs_id   = u.kurs_id
    GROUP BY k.kurs_id, r.cena

    UNION ALL

     Przychód z kursów filii
    SELECT
        r.cena * COUNT(u.kursant_id) AS przychod
    FROM kursyFilia      k
    JOIN rodzajeFilia    r ON k.rodzaj_id = r.rodzaj_id
    JOIN umowy           u ON k.kurs_id   = u.kurs_id
    GROUP BY k.kurs_id, r.cena
);

 
 7. KOSZTY ze wszystkich aktualnych kursów
 Koszt = liczba_godzin_kursu * stawka_godzinowa_wykładowcy
 

SELECT
    SUM(koszt) AS laczne_koszty
FROM (
     Koszty kursów siedziby
    SELECT r.godz * w.stawka AS koszt
    FROM kursySiedziba      k
    JOIN rodzajeSiedziba    r ON k.rodzaj_id     = r.rodzaj_id
    JOIN wykladowcySiedziba w ON k.wykladowca_id = w.wykladowca_id

    UNION ALL

     Koszty kursów filii
    SELECT r.godz * w.stawka AS koszt
    FROM kursyFilia          k
    JOIN rodzajeFilia        r ON k.rodzaj_id     = r.rodzaj_id
    JOIN wykladowcyFilia     w ON k.wykladowca_id = w.wykladowca_id
);

 
 8. ZYSK / STRATA dla każdego prowadzonego kursu
 Zysk = przychód - koszt
 

SELECT
    nazwa_kursu,
    prowadzacy,
    przychod,
    koszt,
    przychod - koszt AS zysk_strata
FROM (
     Kursy siedziby
    SELECT
        r.nazwa                            AS nazwa_kursu,
        w.imie || ' ' || w.nazwisko        AS prowadzacy,
        COUNT(u.kursant_id) * r.cena       AS przychod,
        r.godz * w.stawka                  AS koszt
    FROM kursySiedziba      k
    JOIN rodzajeSiedziba    r  ON k.rodzaj_id     = r.rodzaj_id
    JOIN wykladowcySiedziba w  ON k.wykladowca_id = w.wykladowca_id
    JOIN umowy              u  ON k.kurs_id        = u.kurs_id
    GROUP BY r.nazwa, w.imie, w.nazwisko, r.cena, r.godz, w.stawka

    UNION ALL

     Kursy filii
    SELECT
        r.nazwa                            AS nazwa_kursu,
        w.imie || ' ' || w.nazwisko        AS prowadzacy,
        COUNT(u.kursant_id) * r.cena       AS przychod,
        r.godz * w.stawka                  AS koszt
    FROM kursyFilia         k
    JOIN rodzajeFilia       r  ON k.rodzaj_id     = r.rodzaj_id
    JOIN wykladowcyFilia    w  ON k.wykladowca_id = w.wykladowca_id
    JOIN umowy              u  ON k.kurs_id        = u.kurs_id
    GROUP BY r.nazwa, w.imie, w.nazwisko, r.cena, r.godz, w.stawka
)
ORDER BY nazwa_kursu;

 
 9. ŁĄCZNY ZYSK / STRATA dla wszystkich kursów ogółem
 

SELECT
    SUM(przychod - koszt) AS laczny_zysk_strata
FROM (
     Kursy siedziby
    SELECT
        COUNT(u.kursant_id) * r.cena  AS przychod,
        r.godz * w.stawka             AS koszt
    FROM kursySiedziba      k
    JOIN rodzajeSiedziba    r  ON k.rodzaj_id     = r.rodzaj_id
    JOIN wykladowcySiedziba w  ON k.wykladowca_id = w.wykladowca_id
    JOIN umowy              u  ON k.kurs_id        = u.kurs_id
    GROUP BY k.kurs_id, r.cena, r.godz, w.stawka

    UNION ALL

     Kursy filii
    SELECT
        COUNT(u.kursant_id) * r.cena  AS przychod,
        r.godz * w.stawka             AS koszt
    FROM kursyFilia         k
    JOIN rodzajeFilia       r  ON k.rodzaj_id     = r.rodzaj_id
    JOIN wykladowcyFilia    w  ON k.wykladowca_id = w.wykladowca_id
    JOIN umowy              u  ON k.kurs_id        = u.kurs_id
    GROUP BY k.kurs_id, r.cena, r.godz, w.stawka
);
