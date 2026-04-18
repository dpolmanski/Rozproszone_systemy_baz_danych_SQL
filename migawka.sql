
 
 --ZADANIE 1: REP_wykladowcy
 --Migawka na bazie tabeli wykladowcy z FILII (baza11b)
 --Tryb: COMPLETE, odświeżanie ręczne (ON DEMAND)
 

CREATE MATERIALIZED VIEW REP_wykladowcy
    BUILD IMMEDIATE           wypełnij danymi od razu przy tworzeniu
    REFRESH COMPLETE          odświeżanie pełne (przepisuje wszystkie wiersze)
    ON DEMAND                 odświeżanie tylko na ręczne żądanie
AS
    SELECT * FROM wykladowcy@dblinkFilia;

--Odczyt bieżącej zawartości migawki 
SELECT * FROM REP_wykladowcy;

  [ W SESJI FILII – baza11b ] Dodaj nowego wykładowcę: 
 INSERT INTO wykladowcy VALUES (115, 'NOWA', 'WYKLADOWCZYNI', 110);
 COMMIT;

  Ręczne odświeżenie migawki w trybie COMPLETE 
 (wywołać po dodaniu rekordu w filii)
EXECUTE DBMS_MVIEW.REFRESH('REP_wykladowcy', 'C');

  Odczyt zawartości po odświeżeniu – powinien pojawić się nowy wykładowca 
SELECT * FROM REP_wykladowcy;

 
 ZADANIE 2: REP_godz_wykladowcy_godziny
 Imiona, nazwiska wykładowców z filii + łączna liczba godzin kursów
 Pierwsze zapełnienie: ostatni dzień bieżącego miesiąca
 Następnie odświeżanie: co godzinę
 

CREATE MATERIALIZED VIEW REP_godz_wykladowcy_godziny
    BUILD DEFERRED            nie wypełniaj od razu – czekaj do START WITH
    REFRESH COMPLETE
    ON DEMAND
    START WITH LAST_DAY(SYSDATE)           pierwsze odświeżenie: ostatni dzień miesiąca
    NEXT  SYSDATE + 1/24                   kolejne: co godzinę od momentu ostatniego
AS
    SELECT
        w.wykladowca_id,
        w.imie,
        w.nazwisko,
        SUM(r.godz)   AS laczna_liczba_godzin
    FROM wykladowcy@dblinkFilia  w
    JOIN kursy@dblinkFilia       k  ON w.wykladowca_id = k.wykladowca_id
    JOIN rodzaje@dblinkFilia     r  ON k.rodzaj_id     = r.rodzaj_id
    GROUP BY w.wykladowca_id, w.imie, w.nazwisko;

 Sprawdzenie (przed pierwszym automatycznym odświeżeniem będzie pusta):
SELECT * FROM REP_godz_wykladowcy_godziny;

 Ręczne wypełnienie jeśli nie chcesz czekać do końca miesiąca:
 EXECUTE DBMS_MVIEW.REFRESH('REP_godz_wykladowcy_godziny', 'C');

 
 ZADANIE 3: REP_kursy
 Kursy prowadzone w FILII: nazwa kursu, prowadzący,
 liczba godzin, wysokość opłaty
 Zapełnienie: natychmiastowe (BUILD IMMEDIATE)
 Odświeżanie: co tydzień
 

CREATE MATERIALIZED VIEW REP_kursy
    BUILD IMMEDIATE
    REFRESH COMPLETE
    ON DEMAND
    START WITH SYSDATE                     pierwsze odświeżenie zaraz (już wypełnione)
    NEXT  SYSDATE + 7                      kolejne: co 7 dni
AS
    SELECT
        k.kurs_id,
        r.nazwa                      AS nazwa_kursu,
        w.imie || ' ' || w.nazwisko  AS prowadzacy,
        r.godz                       AS liczba_godzin,
        r.cena                       AS oplata
    FROM kursy@dblinkFilia       k
    JOIN rodzaje@dblinkFilia     r  ON k.rodzaj_id     = r.rodzaj_id
    JOIN wykladowcy@dblinkFilia  w  ON k.wykladowca_id = w.wykladowca_id;

 Sprawdzenie:
SELECT * FROM REP_kursy;

 
 ZADANIE 4: Perspektywa (zwykły widok) na bazie REP_kursy
 Wyświetla kursy Z OBU lokalizacji (filia z migawki + siedziba lokalnie)
 

CREATE OR REPLACE VIEW wszystkieKursyView AS
     Kursy z filii – pobierane z migawki (bez łączenia zdalnego)
    SELECT
        nazwa_kursu,
        prowadzacy,
        liczba_godzin,
        oplata,
        'FILIA'    AS lokalizacja
    FROM REP_kursy

    UNION

     Kursy z siedziby – dane lokalne
    SELECT
        r.nazwa                      AS nazwa_kursu,
        w.imie || ' ' || w.nazwisko  AS prowadzacy,
        r.godz                       AS liczba_godzin,
        r.cena                       AS oplata,
        'SIEDZIBA'                   AS lokalizacja
    FROM kursy       k
    JOIN rodzaje     r  ON k.rodzaj_id     = r.rodzaj_id
    JOIN wykladowcy  w  ON k.wykladowca_id = w.wykladowca_id;

 Sprawdzenie:
SELECT * FROM wszystkieKursyView ORDER BY lokalizacja, nazwa_kursu;

 
 ZADANIE 5: Informacje o utworzonych migawkach użytkownika
 

 Podstawowe informacje (nazwa, tryb odświeżania, ostatnie odświeżenie):
SELECT
    mview_name,
    refresh_mode,
    refresh_method,
    last_refresh_date,
    next_refresh_date
FROM USER_MVIEWS;

 Alternatywnie (starsza perspektywa słownikowa):
 SELECT * FROM USER_SNAPSHOTS;


 
