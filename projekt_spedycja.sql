-- =================================================================================================
-- PROJEKT: SYSTEM OBSŁUGI SPEDYCJI
-- =================================================================================================

SET SERVEROUTPUT ON;
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD HH24:MI';

-- =================================================================================================
-- CZYSZCZENIE BAZY I STAREGO PAKIETU
-- =================================================================================================
BEGIN
    -- Tabele
    BEGIN EXECUTE IMMEDIATE 'DROP TABLE dokumenty_ot PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;
    BEGIN EXECUTE IMMEDIATE 'DROP TABLE zlecenia_ot PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;
    BEGIN EXECUTE IMMEDIATE 'DROP TABLE towary_ot PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;
    BEGIN EXECUTE IMMEDIATE 'DROP TABLE uzytkownicy_ot PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;
    BEGIN EXECUTE IMMEDIATE 'DROP TABLE odcinki_ot PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;
    BEGIN EXECUTE IMMEDIATE 'DROP TABLE sortownie_ot PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;
    BEGIN EXECUTE IMMEDIATE 'DROP TABLE pojazdy_ot PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;

    -- Typy
    BEGIN EXECUTE IMMEDIATE 'DROP TYPE Dokument_transportowy FORCE'; EXCEPTION WHEN OTHERS THEN NULL; END;
    BEGIN EXECUTE IMMEDIATE 'DROP TYPE Zlecenie FORCE'; EXCEPTION WHEN OTHERS THEN NULL; END;
    BEGIN EXECUTE IMMEDIATE 'DROP TYPE Historia_Nt FORCE'; EXCEPTION WHEN OTHERS THEN NULL; END;
    BEGIN EXECUTE IMMEDIATE 'DROP TYPE WpisHistorii FORCE'; EXCEPTION WHEN OTHERS THEN NULL; END;
    BEGIN EXECUTE IMMEDIATE 'DROP TYPE Towar FORCE'; EXCEPTION WHEN OTHERS THEN NULL; END;
    BEGIN EXECUTE IMMEDIATE 'DROP TYPE Oznaczenia_Vry FORCE'; EXCEPTION WHEN OTHERS THEN NULL; END;
    BEGIN EXECUTE IMMEDIATE 'DROP TYPE Uzytkownik FORCE'; EXCEPTION WHEN OTHERS THEN NULL; END;
    BEGIN EXECUTE IMMEDIATE 'DROP TYPE Odcinek_Trasy FORCE'; EXCEPTION WHEN OTHERS THEN NULL; END;
    BEGIN EXECUTE IMMEDIATE 'DROP TYPE Sortownia FORCE'; EXCEPTION WHEN OTHERS THEN NULL; END;
    BEGIN EXECUTE IMMEDIATE 'DROP TYPE Pojazd FORCE'; EXCEPTION WHEN OTHERS THEN NULL; END;
    
    -- Pakiety
    BEGIN EXECUTE IMMEDIATE 'DROP PACKAGE pk_spedycja'; EXCEPTION WHEN OTHERS THEN NULL; END;
    BEGIN EXECUTE IMMEDIATE 'DROP PACKAGE pk_administrator'; EXCEPTION WHEN OTHERS THEN NULL; END;
    BEGIN EXECUTE IMMEDIATE 'DROP PACKAGE pk_spedytor'; EXCEPTION WHEN OTHERS THEN NULL; END;
    BEGIN EXECUTE IMMEDIATE 'DROP PACKAGE pk_kurier'; EXCEPTION WHEN OTHERS THEN NULL; END;
    BEGIN EXECUTE IMMEDIATE 'DROP PACKAGE pk_klient'; EXCEPTION WHEN OTHERS THEN NULL; END;

    -- Sekwencje
    BEGIN EXECUTE IMMEDIATE 'DROP SEQUENCE seq_odcinki'; EXCEPTION WHEN OTHERS THEN NULL; END;
END;
/

-- =================================================================================================
-- TYPY OBIEKTOWE
-- =================================================================================================

CREATE OR REPLACE TYPE Sortownia AS OBJECT (
    id_sortowni NUMBER,
    miasto VARCHAR2(50),
    kod_pocztowy VARCHAR2(6)
);
/

CREATE OR REPLACE TYPE Odcinek_Trasy AS OBJECT (
    id_odcinka NUMBER,
    skad_ref REF Sortownia,
    dokad_ref REF Sortownia,
    dystans_km NUMBER,
    czas_minuty NUMBER
);
/

CREATE OR REPLACE TYPE Uzytkownik AS OBJECT (
    id_uzytkownika NUMBER,
    rola VARCHAR2(20), -- 'KLIENT', 'SPEDYTOR', 'KURIER'
    imie VARCHAR2(30),
    nazwisko VARCHAR2(50),
    adres VARCHAR2(100),
    telefon VARCHAR2(9),
    firma VARCHAR2(50),    -- Tylko kurier
    godzina_od NUMBER,     -- Tylko kurier
    godzina_do NUMBER      -- Tylko kurier
);
/

CREATE OR REPLACE TYPE Pojazd AS OBJECT (
    id_pojazdu NUMBER,
    nr_rejestracyjny VARCHAR2(10),
    ladownosc_kg NUMBER,        
    aktualne_obciazenie NUMBER 
);
/

CREATE OR REPLACE TYPE Oznaczenia_Vry AS VARRAY(5) OF VARCHAR2(30);
/

CREATE OR REPLACE TYPE Towar AS OBJECT (
    id_towaru NUMBER,
    nazwa VARCHAR2(100),
    waga NUMBER,
    objetosc NUMBER,
    wartosc NUMBER,
    nr_ubezpieczenia NUMBER,
    lista_oznaczen Oznaczenia_Vry,
    
    MEMBER FUNCTION oblicz_koszt_ubezpieczenia RETURN NUMBER
);
/

CREATE OR REPLACE TYPE BODY Towar AS
    MEMBER FUNCTION oblicz_koszt_ubezpieczenia RETURN NUMBER IS
    BEGIN
        IF self.wartosc > 10000 THEN RETURN self.wartosc * 0.02; ELSE RETURN 0; END IF;
    END;
END;
/

CREATE OR REPLACE TYPE WpisHistorii AS OBJECT (
    data_zdarzenia DATE,
    opis VARCHAR2(200),
    autor VARCHAR2(50)
);
/
CREATE OR REPLACE TYPE Historia_Nt AS TABLE OF WpisHistorii;
/

CREATE OR REPLACE TYPE Zlecenie AS OBJECT (
    id_zlecenia NUMBER,
    punktA VARCHAR2(100),
    punktB VARCHAR2(100),
    warunek VARCHAR2(50),
    termin DATE,
    data_utworzenia DATE,
    koszt_calkowity NUMBER,
    
    nadawca_ref REF Uzytkownik,
    odbiorca_ref REF Uzytkownik,
    spedytor_ref REF Uzytkownik,
    kurier_ref REF Uzytkownik,
    towar_ref REF Towar,
    
    historia Historia_Nt
);
/

CREATE OR REPLACE TYPE Dokument_transportowy AS OBJECT (
    id_dokumentu NUMBER,
    typ VARCHAR2(15),
    data_dokumentu DATE,
    kwota NUMBER,
    zlecenie_ref REF Zlecenie
);
/

-- =================================================================================================
-- TABELE OBIEKTOWE
-- =================================================================================================

CREATE TABLE sortownie_ot OF Sortownia (id_sortowni PRIMARY KEY, miasto NOT NULL UNIQUE);

CREATE TABLE odcinki_ot OF Odcinek_Trasy (
    id_odcinka PRIMARY KEY,
    skad_ref SCOPE IS sortownie_ot,
    dokad_ref SCOPE IS sortownie_ot,
    dystans_km CHECK(dystans_km > 0),
    czas_minuty CHECK(czas_minuty > 0)
);

CREATE TABLE uzytkownicy_ot OF Uzytkownik (
    id_uzytkownika PRIMARY KEY,
    rola NOT NULL,
    imie NOT NULL,
    nazwisko NOT NULL,
    telefon NOT NULL,
    CONSTRAINT chk_rola CHECK (rola IN ('KLIENT', 'SPEDYTOR', 'KURIER')),
    CONSTRAINT chk_kurier_dane CHECK ((rola <> 'KURIER') OR (godzina_od IS NOT NULL AND godzina_do IS NOT NULL AND firma IS NOT NULL)),
    godzina_od CHECK(godzina_od > 0 AND godzina_od < 24),
    godzina_do CHECK(godzina_do > 0 AND godzina_do < 24)
);

CREATE TABLE pojazdy_ot OF Pojazd (
    id_pojazdu PRIMARY KEY,
    ladownosc_kg CHECK (ladownosc_kg > 0),
    aktualne_obciazenie DEFAULT 0
);

CREATE TABLE towary_ot OF Towar (
    id_towaru PRIMARY KEY,
    nazwa NOT NULL,
    waga CHECK( waga > 0),
    objetosc CHECK( objetosc> 0),
    wartosc CHECK( wartosc > 0),
    CONSTRAINT ubezpieczenie_drogich_przesylek CHECK ((wartosc <= 10000) OR (nr_ubezpieczenia IS NOT NULL))
);

CREATE TABLE zlecenia_ot OF Zlecenie (
    id_zlecenia PRIMARY KEY,
    punktA NOT NULL,
    punktB NOT NULL,
    termin NOT NULL,
    data_utworzenia DEFAULT SYSDATE,
    koszt_calkowity DEFAULT 0,
    CONSTRAINT sprawdz_warunek CHECK (warunek IN ('standard', 'ekspres', 'chłodnia')),
    CONSTRAINT poprawny_termin CHECK (termin >= data_utworzenia),
    nadawca_ref SCOPE IS uzytkownicy_ot,
    odbiorca_ref SCOPE IS uzytkownicy_ot,
    spedytor_ref SCOPE IS uzytkownicy_ot,
    kurier_ref SCOPE IS uzytkownicy_ot,
    towar_ref SCOPE IS towary_ot
) NESTED TABLE historia STORE AS tab_historia_zlecenia;

CREATE TABLE dokumenty_ot OF Dokument_transportowy (
    id_dokumentu PRIMARY KEY,
    CONSTRAINT sprwadz_typ CHECK (typ IN ('faktura', 'list przewozowy', 'dokument celny')),
    CONSTRAINT sprawdz_kwote CHECK (kwota > 0),
    data_dokumentu DEFAULT SYSDATE,
    zlecenie_ref SCOPE IS zlecenia_ot
);

CREATE SEQUENCE seq_odcinki START WITH 1;

-- =================================================================================================
-- WYZWALACZE
-- =================================================================================================

-- Unikalność telefonu
CREATE OR REPLACE TRIGGER trg_unique_phone
BEFORE INSERT OR UPDATE ON uzytkownicy_ot
FOR EACH ROW
DECLARE v_count NUMBER;
BEGIN
    IF NOT REGEXP_LIKE(:NEW.telefon, '^[0-9]{9}$') THEN 
        RAISE_APPLICATION_ERROR(-20010, 'Telefon musi mieć 9 cyfr.'); 
    END IF;
    SELECT COUNT(*) INTO v_count 
    FROM uzytkownicy_ot 
    WHERE telefon = :NEW.telefon AND id_uzytkownika <> :NEW.id_uzytkownika;
    IF v_count > 0 THEN 
        RAISE_APPLICATION_ERROR(-20011, 'Numer telefonu zajęty!'); 
    END IF;
END;
/

-- Nadawca != Odbiorca
CREATE OR REPLACE TRIGGER trg_check_nadawca_odbiorca
BEFORE INSERT OR UPDATE ON zlecenia_ot
FOR EACH ROW
DECLARE 
    v_nad Uzytkownik; 
    v_odb Uzytkownik;
BEGIN
    SELECT DEREF(:NEW.nadawca_ref) INTO v_nad FROM DUAL;
    SELECT DEREF(:NEW.odbiorca_ref) INTO v_odb FROM DUAL;
    IF v_nad.id_uzytkownika = v_odb.id_uzytkownika THEN 
        RAISE_APPLICATION_ERROR(-20050, 'Nadawca = Odbiorca!'); 
    END IF;
END;
/

-- Walidacja lokalizacji (Miasta muszą istnieć w tabeli sortowni)
CREATE OR REPLACE TRIGGER trg_check_locations
BEFORE INSERT OR UPDATE ON zlecenia_ot
FOR EACH ROW
DECLARE
    v_count_a NUMBER;
    v_count_b NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_count_a 
    FROM sortownie_ot 
    WHERE miasto = :NEW.punktA;

    IF v_count_a = 0 THEN
        RAISE_APPLICATION_ERROR(-20070, 'Błąd: Miasto nadania (' || :NEW.punktA || ') nie jest obsługiwane (brak sortowni)!');
    END IF;

    SELECT COUNT(*) INTO v_count_b 
    FROM sortownie_ot 
    WHERE miasto = :NEW.punktB;

    IF v_count_b = 0 THEN
        RAISE_APPLICATION_ERROR(-20071, 'Błąd: Miasto odbioru (' || :NEW.punktB || ') nie jest obsługiwane (brak sortowni)!');
    END IF;
END;
/


-- Walidacja Kuriera
CREATE OR REPLACE TRIGGER trg_kurier_hours
BEFORE INSERT OR UPDATE ON zlecenia_ot
FOR EACH ROW
DECLARE
    v_godzina NUMBER; v_kurier Uzytkownik; v_konflikty NUMBER;
BEGIN
    SELECT DEREF(:NEW.kurier_ref) INTO v_kurier FROM DUAL;
    IF v_kurier.rola <> 'KURIER' THEN 
        RAISE_APPLICATION_ERROR(-20060, 'Osoba nie jest kurierem!'); 
    END IF;
    
    v_godzina := TO_NUMBER(TO_CHAR(:NEW.termin, 'HH24'));
    IF v_godzina < v_kurier.godzina_od OR v_godzina >= v_kurier.godzina_do THEN 
        RAISE_APPLICATION_ERROR(-20030, 'Poza godzinami pracy'); 
    END IF;
    
    SELECT COUNT(*) INTO v_konflikty 
    FROM zlecenia_ot z 
    WHERE z.kurier_ref = :NEW.kurier_ref AND z.termin = :NEW.termin AND z.id_zlecenia <> :NEW.id_zlecenia;
    
    IF v_konflikty > 0 THEN 
        RAISE_APPLICATION_ERROR(-20032, 'Kurier zajęty!'); 
    END IF;
    IF :NEW.termin < :NEW.data_utworzenia THEN 
        RAISE_APPLICATION_ERROR(-20031, 'Termin z przeszłości'); 
    END IF;
END;
/

-- Walidacja Towaru
CREATE OR REPLACE TRIGGER trg_towar_constraints
BEFORE INSERT OR UPDATE ON towary_ot
FOR EACH ROW
BEGIN
    IF :NEW.waga > 30 AND :NEW.lista_oznaczen IS NULL THEN 
        RAISE_APPLICATION_ERROR(-20020, 'Brak oznaczonego ciężkiego towaru!'); 
    END IF;
    IF :NEW.wartosc > 10000 AND :NEW.nr_ubezpieczenia IS NULL THEN 
        RAISE_APPLICATION_ERROR(-20021, 'Brak ubezpieczenia!'); 
    END IF;
END;
/

-- Walidacja Dokumentu
CREATE OR REPLACE TRIGGER TRG_DOKUMENT_DATE 
BEFORE INSERT OR UPDATE ON DOKUMENTY_OT 
FOR EACH ROW
DECLARE v_term DATE;
BEGIN
    SELECT z.termin INTO v_term 
    FROM zlecenia_ot z 
    WHERE REF(z) = :NEW.zlecenie_ref;
    IF :NEW.data_dokumentu > v_term THEN 
        RAISE_APPLICATION_ERROR(-20001, 'Data dokumentu > termin!'); 
    END IF; 
EXCEPTION WHEN NO_DATA_FOUND THEN NULL; END;
/

-- =================================================================================================
-- PAKIETY
-- =================================================================================================

-- PAKIET ADMINISTRATORA
CREATE OR REPLACE PACKAGE pk_administrator AS
    -- Zarządzanie infrastrukturą
    PROCEDURE init_mapa;
    PROCEDURE dodaj_pojazd(p_id NUMBER, p_nr VARCHAR2, p_ladownosc NUMBER);
    
    -- Zarządzanie pracownikami i towarami
    PROCEDURE create_spedytor(p_id NUMBER, p_imie VARCHAR2, p_nazwisko VARCHAR2, p_adres VARCHAR2, p_tel VARCHAR2);
    PROCEDURE create_kurier(p_id NUMBER, p_imie VARCHAR2, p_nazwisko VARCHAR2, p_firma VARCHAR2, p_tel VARCHAR2, p_od NUMBER, p_do NUMBER);
    PROCEDURE create_towar(p_id NUMBER, p_nazwa VARCHAR2, p_waga NUMBER, p_obj NUMBER, p_wart NUMBER, p_ubezp NUMBER DEFAULT NULL, p_ozn VARCHAR2 DEFAULT NULL);
    
    -- Administrator też może tworzyć klientów (pełna kontrola)
    PROCEDURE create_klient(p_id NUMBER, p_imie VARCHAR2, p_nazwisko VARCHAR2, p_adres VARCHAR2, p_tel VARCHAR2);
END pk_administrator;
/

CREATE OR REPLACE PACKAGE BODY pk_administrator AS

    -- Prywatna procedura pomocnicza do tworzenia userów
    PROCEDURE create_uzytkownik_priv(p_id NUMBER, p_rola VARCHAR2, p_imie VARCHAR2, p_nazwisko VARCHAR2, p_adres VARCHAR2, p_tel VARCHAR2, p_firma VARCHAR2 DEFAULT NULL, p_od NUMBER DEFAULT NULL, p_do NUMBER DEFAULT NULL) IS
    BEGIN 
        INSERT INTO uzytkownicy_ot VALUES (Uzytkownik(p_id, p_rola, p_imie, p_nazwisko, p_adres, p_tel, p_firma, p_od, p_do)); 
    END;

    -- Prywatna procedura do mapy
    PROCEDURE dodaj_odcinek(p_skad VARCHAR2, p_dokad VARCHAR2, p_km NUMBER, p_min NUMBER) IS
        v_skad REF Sortownia; v_dokad REF Sortownia;
    BEGIN
        SELECT REF(s) INTO v_skad FROM sortownie_ot s WHERE miasto = p_skad;
        SELECT REF(s) INTO v_dokad FROM sortownie_ot s WHERE miasto = p_dokad;
        INSERT INTO odcinki_ot VALUES (Odcinek_Trasy(seq_odcinki.NEXTVAL, v_skad, v_dokad, p_km, p_min));
        INSERT INTO odcinki_ot VALUES (Odcinek_Trasy(seq_odcinki.NEXTVAL, v_dokad, v_skad, p_km, p_min));
    END;

    PROCEDURE init_mapa IS
    BEGIN
        DELETE FROM dokumenty_ot;
        DELETE FROM zlecenia_ot;
        DELETE FROM towary_ot;
        DELETE FROM pojazdy_ot;
        DELETE FROM odcinki_ot;
        DELETE FROM sortownie_ot;
        DELETE FROM uzytkownicy_ot;
        
        INSERT INTO sortownie_ot VALUES (Sortownia(1, 'Warszawa', '00-001'));
        INSERT INTO sortownie_ot VALUES (Sortownia(2, 'Łódź', '90-001'));
        INSERT INTO sortownie_ot VALUES (Sortownia(3, 'Poznań', '60-001'));
        INSERT INTO sortownie_ot VALUES (Sortownia(4, 'Wrocław', '50-001'));
        INSERT INTO sortownie_ot VALUES (Sortownia(5, 'Kraków', '30-001'));
        INSERT INTO sortownie_ot VALUES (Sortownia(6, 'Gdańsk', '80-001'));
        INSERT INTO sortownie_ot VALUES (Sortownia(7, 'Katowice', '40-001'));
        
        dodaj_odcinek('Warszawa', 'Łódź', 130, 90);
        dodaj_odcinek('Warszawa', 'Gdańsk', 340, 240);
        dodaj_odcinek('Warszawa', 'Kraków', 290, 210);
        dodaj_odcinek('Warszawa', 'Poznań', 310, 180);
        dodaj_odcinek('Łódź', 'Wrocław', 220, 150);
        dodaj_odcinek('Łódź', 'Katowice', 200, 140);
        dodaj_odcinek('Wrocław', 'Poznań', 180, 110);
        dodaj_odcinek('Kraków', 'Katowice', 80, 60);
        dodaj_odcinek('Poznań', 'Gdańsk', 300, 200);
        COMMIT;
    END;

    PROCEDURE dodaj_pojazd(p_id NUMBER, p_nr VARCHAR2, p_ladownosc NUMBER) IS
    BEGIN 
        INSERT INTO pojazdy_ot VALUES (Pojazd(p_id, p_nr, p_ladownosc, 0));
    END;

    PROCEDURE create_spedytor(p_id NUMBER, p_imie VARCHAR2, p_nazwisko VARCHAR2, p_adres VARCHAR2, p_tel VARCHAR2) IS
    BEGIN
        create_uzytkownik_priv(p_id, 'SPEDYTOR', p_imie, p_nazwisko, p_adres, p_tel); 
    END;
    
    PROCEDURE create_kurier(p_id NUMBER, p_imie VARCHAR2, p_nazwisko VARCHAR2, p_firma VARCHAR2, p_tel VARCHAR2, p_od NUMBER, p_do NUMBER) IS
    BEGIN
        create_uzytkownik_priv(p_id, 'KURIER', p_imie, p_nazwisko, NULL, p_tel, p_firma, p_od, p_do);
    END;

    PROCEDURE create_klient(p_id NUMBER, p_imie VARCHAR2, p_nazwisko VARCHAR2, p_adres VARCHAR2, p_tel VARCHAR2) IS
    BEGIN 
        create_uzytkownik_priv(p_id, 'KLIENT', p_imie, p_nazwisko, p_adres, p_tel); 
    END;

    PROCEDURE create_towar(p_id NUMBER, p_nazwa VARCHAR2, p_waga NUMBER, p_obj NUMBER, p_wart NUMBER, p_ubezp NUMBER DEFAULT NULL, p_ozn VARCHAR2 DEFAULT NULL) IS
        v_oznaczenia Oznaczenia_Vry;
    BEGIN
        IF p_ozn IS NOT NULL THEN v_oznaczenia := Oznaczenia_Vry(p_ozn); 
        ELSE v_oznaczenia := NULL; 
        END IF;     
        INSERT INTO towary_ot VALUES (Towar(p_id, p_nazwa, p_waga, p_obj, p_wart, p_ubezp, v_oznaczenia));
    END;
END pk_administrator;
/

-- PAKIET SPEDYTORA
CREATE OR REPLACE PACKAGE pk_spedytor AS
    -- Rejestracja klientów
    PROCEDURE create_klient(p_id NUMBER, p_imie VARCHAR2, p_nazwisko VARCHAR2, p_adres VARCHAR2, p_tel VARCHAR2);
    
    -- Obsługa zleceń
    PROCEDURE create_zlecenie(p_id NUMBER, p_ptA VARCHAR2, p_ptB VARCHAR2, p_warunek VARCHAR2, p_termin DATE, p_id_nad NUMBER, p_id_odb NUMBER, p_id_sped NUMBER, p_id_kur NUMBER, p_id_tow NUMBER);
    PROCEDURE add_dokument(p_id NUMBER, p_typ VARCHAR2, p_kwota NUMBER, p_id_zlec NUMBER);
    PROCEDURE dodaj_status(p_id_zlec NUMBER, p_opis VARCHAR2);
    
    -- Logistyka i algorytmy (Publiczne, bo używane w scenariuszu testowym do wyświetlania)
    FUNCTION pobierz_dystans_km(p_start VARCHAR2, p_koniec VARCHAR2) RETURN NUMBER;
    FUNCTION znajdz_najszybsza_trase(p_start VARCHAR2, p_koniec VARCHAR2) RETURN VARCHAR2;
    PROCEDURE zaladuj_pojazd_algorytm(p_id_pojazdu NUMBER, p_miasto_startowe VARCHAR2);
END pk_spedytor;
/

CREATE OR REPLACE PACKAGE BODY pk_spedytor AS

    PROCEDURE create_klient(p_id NUMBER, p_imie VARCHAR2, p_nazwisko VARCHAR2, p_adres VARCHAR2, p_tel VARCHAR2) IS
    BEGIN 
        INSERT INTO uzytkownicy_ot VALUES (Uzytkownik(p_id, 'KLIENT', p_imie, p_nazwisko, p_adres, p_tel, NULL, NULL, NULL)); 
    END;

    PROCEDURE dodaj_status(p_id_zlec NUMBER, p_opis VARCHAR2) IS
    BEGIN 
        INSERT INTO TABLE(SELECT z.historia FROM zlecenia_ot z WHERE z.id_zlecenia = p_id_zlec) VALUES (WpisHistorii(SYSDATE, p_opis, USER));
    END;

    FUNCTION pobierz_dystans_km(p_start VARCHAR2, p_koniec VARCHAR2) RETURN NUMBER IS
        v_dystans NUMBER;
    BEGIN
        WITH trasy (id_dokad, suma_km, sciezka) AS (
            SELECT o.dokad_ref, o.dystans_km, CAST(s1.miasto || '/' || s2.miasto AS VARCHAR2(4000))
            FROM odcinki_ot o 
            JOIN sortownie_ot s1 ON REF(s1) = o.skad_ref
            JOIN sortownie_ot s2 ON REF(s2) = o.dokad_ref 
            WHERE s1.miasto = p_start
            
            UNION ALL
            
            SELECT o.dokad_ref, t.suma_km + o.dystans_km, CAST(t.sciezka || '/' || s2.miasto AS VARCHAR2(4000))
            FROM odcinki_ot o
            JOIN trasy t ON t.id_dokad = o.skad_ref
            JOIN sortownie_ot s2 ON REF(s2) = o.dokad_ref 
            WHERE t.suma_km < 3000 
            AND INSTR(t.sciezka, s2.miasto) = 0 
        )
        SELECT suma_km INTO v_dystans FROM trasy t
        JOIN sortownie_ot s_cel ON REF(s_cel) = t.id_dokad
        WHERE s_cel.miasto = p_koniec ORDER BY suma_km ASC FETCH FIRST 1 ROW ONLY;
        
        RETURN v_dystans;
    EXCEPTION WHEN NO_DATA_FOUND THEN RETURN 0; 
    END;

    FUNCTION znajdz_najszybsza_trase(p_start VARCHAR2, p_koniec VARCHAR2) RETURN VARCHAR2 IS
        v_sciezka VARCHAR2(1000); 
        v_czas NUMBER; 
        v_dystans NUMBER;
    BEGIN
        WITH trasy (id_dokad, sciezka, suma_czas, suma_km) AS (
            SELECT o.dokad_ref, CAST(s1.miasto || ' -> ' || s2.miasto AS VARCHAR2(1000)), o.czas_minuty, o.dystans_km
            FROM odcinki_ot o 
            JOIN sortownie_ot s1 ON REF(s1) = o.skad_ref 
            JOIN sortownie_ot s2 ON REF(s2) = o.dokad_ref 
            WHERE s1.miasto = p_start
            
            UNION ALL
            
            SELECT o.dokad_ref, CAST(t.sciezka || ' -> ' || s2.miasto AS VARCHAR2(1000)), t.suma_czas + o.czas_minuty, t.suma_km + o.dystans_km
            FROM odcinki_ot o 
            JOIN trasy t ON t.id_dokad = o.skad_ref 
            JOIN sortownie_ot s2 ON REF(s2) = o.dokad_ref 
            WHERE INSTR(t.sciezka, s2.miasto) = 0
        )
        SELECT sciezka, suma_czas, suma_km INTO v_sciezka, v_czas, v_dystans
        FROM trasy t 
        JOIN sortownie_ot s_cel ON REF(s_cel) = t.id_dokad 
        WHERE s_cel.miasto = p_koniec
        ORDER BY suma_czas ASC FETCH FIRST 1 ROW ONLY;
        RETURN 'TRASA: ' || v_sciezka || ' (' || v_dystans || 'km, ' || TRUNC(v_czas/60) || 'h ' || MOD(v_czas, 60) || 'm)';
    EXCEPTION WHEN NO_DATA_FOUND THEN RETURN 'Nie znaleziono połączenia!'; 
    END;

    PROCEDURE create_zlecenie(p_id NUMBER, p_ptA VARCHAR2, p_ptB VARCHAR2, p_warunek VARCHAR2, p_termin DATE, p_id_nad NUMBER, p_id_odb NUMBER, p_id_sped NUMBER, p_id_kur NUMBER, p_id_tow NUMBER) IS
        v_nad_ref REF Uzytkownik; 
        v_odb_ref REF Uzytkownik; 
        v_sped_ref REF Uzytkownik; 
        v_kur_ref REF Uzytkownik; 
        v_tow_ref REF Towar;
        v_towar Towar; 
        v_dystans NUMBER; v_koszt NUMBER;
    BEGIN
        SELECT REF(u) INTO v_nad_ref FROM uzytkownicy_ot u WHERE id_uzytkownika = p_id_nad;
        SELECT REF(u) INTO v_odb_ref FROM uzytkownicy_ot u WHERE id_uzytkownika = p_id_odb;
        SELECT REF(u) INTO v_sped_ref FROM uzytkownicy_ot u WHERE id_uzytkownika = p_id_sped;
        SELECT REF(u) INTO v_kur_ref FROM uzytkownicy_ot u WHERE id_uzytkownika = p_id_kur;
        SELECT REF(t), VALUE(t) INTO v_tow_ref, v_towar FROM towary_ot t WHERE id_towaru = p_id_tow;

        v_dystans := pobierz_dystans_km(p_ptA, p_ptB);
        
        -- Wycena
        v_koszt := v_dystans * 0.2; 
        v_koszt := v_koszt + (v_towar.waga * 0.1);
        v_koszt := v_koszt + v_towar.oblicz_koszt_ubezpieczenia();
        
        IF p_warunek = 'ekspres' THEN v_koszt := v_koszt + 10;
        ELSIF p_warunek = 'chłodnia' THEN v_koszt := v_koszt + 20; END IF;
        
        IF v_dystans = 0 THEN v_koszt := v_koszt + 50; END IF;

        INSERT INTO zlecenia_ot VALUES (
            Zlecenie(p_id, p_ptA, p_ptB, p_warunek, p_termin, SYSDATE, v_koszt, 
            v_nad_ref, v_odb_ref, v_sped_ref, v_kur_ref, v_tow_ref, Historia_Nt())
        );
        dodaj_status(p_id, 'Utworzono zlecenie. Koszt: ' || v_koszt || ' PLN (Dystans: ' || v_dystans || ' km)');
    EXCEPTION WHEN NO_DATA_FOUND THEN 
        RAISE_APPLICATION_ERROR(-20040, 'Błąd danych.'); 
    END;

    PROCEDURE zaladuj_pojazd_algorytm(p_id_pojazdu NUMBER, p_miasto_startowe VARCHAR2) IS
        v_pojazd Pojazd;
        v_dystans NUMBER; v_zaladowano_kg NUMBER := 0;
        CURSOR c_paczki IS
            SELECT z.id_zlecenia, z.punktB, t.waga, t.wartosc, t.nazwa
            FROM zlecenia_ot z JOIN towary_ot t ON REF(t) = z.towar_ref
            WHERE z.punktA = p_miasto_startowe
            ORDER BY pobierz_dystans_km(z.punktA, z.punktB) DESC, t.wartosc DESC;
    BEGIN
        SELECT VALUE(p) INTO v_pojazd FROM pojazdy_ot p WHERE id_pojazdu = p_id_pojazdu;
        v_zaladowano_kg := v_pojazd.aktualne_obciazenie;
        
        DBMS_OUTPUT.PUT_LINE('--- ŁADOWANIE POJAZDU ' || v_pojazd.nr_rejestracyjny || ' w ' || p_miasto_startowe || ' ---');
        DBMS_OUTPUT.PUT_LINE('Limit: ' || v_pojazd.ladownosc_kg || 'kg. (Od najdalszych do najbliższych)');

        FOR r IN c_paczki LOOP
            v_dystans := pobierz_dystans_km(p_miasto_startowe, r.punktB);
            
            IF (v_zaladowano_kg + r.waga) <= v_pojazd.ladownosc_kg THEN
                v_zaladowano_kg := v_zaladowano_kg + r.waga;
                DBMS_OUTPUT.PUT_LINE('[+] ZAŁADOWANO ID:' || r.id_zlecenia || ' do ' || r.punktB || ' (' || v_dystans || 'km) - ' || r.waga || 'kg');
                dodaj_status(r.id_zlecenia, 'Załadowano na ' || v_pojazd.nr_rejestracyjny);
            ELSE
                DBMS_OUTPUT.PUT_LINE('[-] BRAK MIEJSCA ID:' || r.id_zlecenia || ' (' || r.waga || 'kg)');
            END IF;
        END LOOP;
        
        UPDATE pojazdy_ot SET aktualne_obciazenie = v_zaladowano_kg WHERE id_pojazdu = p_id_pojazdu;
    END;

    PROCEDURE add_dokument(p_id NUMBER, p_typ VARCHAR2, p_kwota NUMBER, p_id_zlec NUMBER) IS
        v_zlec_ref REF Zlecenie;
    BEGIN
        SELECT REF(z) INTO v_zlec_ref FROM zlecenia_ot z 
        WHERE id_zlecenia = p_id_zlec;
        INSERT INTO dokumenty_ot VALUES (Dokument_transportowy(p_id, p_typ, SYSDATE, p_kwota, v_zlec_ref));
    END;

END pk_spedytor;
/

-- PAKIET KURIERA
CREATE OR REPLACE PACKAGE pk_kurier AS
    FUNCTION get_zlecenia_by_kurier(p_id_kuriera NUMBER) RETURN SYS_REFCURSOR;
END pk_kurier;
/

CREATE OR REPLACE PACKAGE BODY pk_kurier AS
    FUNCTION get_zlecenia_by_kurier(p_id_kuriera NUMBER) RETURN SYS_REFCURSOR IS
        v_cursor SYS_REFCURSOR;
    BEGIN 
        OPEN v_cursor FOR SELECT * FROM zlecenia_ot z 
        WHERE z.kurier_ref.id_uzytkownika = p_id_kuriera; 
        RETURN v_cursor;
    END;
END pk_kurier;
/

-- PAKIET KLIENTA
CREATE OR REPLACE PACKAGE pk_klient AS
    FUNCTION get_active_zlecenia RETURN SYS_REFCURSOR;
END pk_klient;
/

CREATE OR REPLACE PACKAGE BODY pk_klient AS
    FUNCTION get_active_zlecenia RETURN SYS_REFCURSOR IS
        v_cursor SYS_REFCURSOR;
    BEGIN
        OPEN v_cursor FOR SELECT * FROM zlecenia_ot 
        WHERE termin >= SYSDATE; 
        RETURN v_cursor;
    END;
END pk_klient;
/

-- =================================================================================================
-- TESTY
-- =================================================================================================

SET SERVEROUTPUT ON;

DECLARE
    v_start VARCHAR2(50) := 'Warszawa';
    v_current VARCHAR2(50);
BEGIN
    DBMS_OUTPUT.PUT_LINE('===================================================');
    DBMS_OUTPUT.PUT_LINE('=== ETAP 1: INICJALIZACJA (ADMINISTRATOR) ===');
    pk_administrator.init_mapa;
    
    -- Tworzenie użytkowników (Administrator)
    pk_administrator.create_klient(1, 'Jan', 'Kowalski', 'Warszawa', '111111111');
    pk_administrator.create_klient(2, 'Anna', 'Nowak', 'Gdańsk', '222222222');
    pk_administrator.create_spedytor(3, 'Log', 'Trans', 'Poznań', '333333333');
    pk_administrator.create_kurier(4, 'Szybki', 'Joe', 'DHL', '444444444', 8, 20);
    
    -- Dodanie floty i towarów (Administrator)
    pk_administrator.dodaj_pojazd(1, 'WA 12345', 1000); 
    pk_administrator.create_towar(1, 'Lekka Paczka', 10, 1, 100);        
    pk_administrator.create_towar(2, 'Paleta Ciężka', 600, 1, 20000, 999, 'CIĘŻKI'); 
    pk_administrator.create_towar(3, 'Meble', 450, 2, 1000, NULL, 'CIĘŻKI');            

    DBMS_OUTPUT.PUT_LINE('=== ETAP 2: ZLECENIA I WYCENA (SPEDYTOR) ===');
    
    -- Tworzenie zleceń (Spedytor)
    pk_spedytor.create_zlecenie(101, 'Warszawa', 'Gdańsk', 'standard',
        TRUNC(SYSDATE)+1 + 10/24, 1, 2, 3, 4, 1);
    
    pk_spedytor.create_zlecenie(102, 'Warszawa', 'Kraków', 'ekspres',
        TRUNC(SYSDATE)+1 + 12/24, 1, 2, 3, 4, 2);
    
    pk_spedytor.create_zlecenie(103, 'Warszawa', 'Łódź', 'standard',
        TRUNC(SYSDATE)+1 + 14/24, 1, 2, 3, 4, 3);

    -- Wyświetlanie
    FOR r IN (SELECT id_zlecenia, punktB, koszt_calkowity FROM zlecenia_ot) LOOP
        DBMS_OUTPUT.PUT_LINE('Zlecenie ' || r.id_zlecenia || ' do ' || r.punktB || ': ' || r.koszt_calkowity || ' PLN');
    END LOOP;

    DBMS_OUTPUT.PUT_LINE('=== ETAP 3: ALGORYTM ZAŁADUNKU (SPEDYTOR) ===');
    pk_spedytor.zaladuj_pojazd_algorytm(1, 'Warszawa');

    DBMS_OUTPUT.PUT_LINE('=== ETAP 4: ROUTING (SPEDYTOR) ===');

    v_current := v_start;

    FOR r IN (
    SELECT DISTINCT z.punktB
    FROM zlecenia_ot z
    WHERE z.punktA = v_start
        AND EXISTS (
        SELECT 1
        FROM TABLE(z.historia) h
        WHERE h.opis LIKE 'Załadowano na%'
        )
    ORDER BY pk_spedytor.pobierz_dystans_km(v_start, z.punktB)
    ) LOOP
    DBMS_OUTPUT.PUT_LINE(pk_spedytor.znajdz_najszybsza_trase(v_current, r.punktB));
    v_current := r.punktB;
    END LOOP;

    DBMS_OUTPUT.PUT_LINE('===================================================');
END;
/

BEGIN
    DBMS_OUTPUT.PUT_LINE('--- TEST: DUPLIKAT TELEFONU ---');
    pk_administrator.create_klient(10, 'Piotr', 'Testowy', 'Łódź', '111111111');
END;
/

BEGIN
    DBMS_OUTPUT.PUT_LINE('--- TEST: NADAWCA = ODBIORCA ---');
    pk_spedytor.create_zlecenie(201, 'Warszawa', 'Gdańsk', 'standard', TRUNC(SYSDATE)+2 + 10/24, 1, 1, 3, 4, 1);
END;
/

BEGIN
    DBMS_OUTPUT.PUT_LINE('--- TEST: NIEISTNIEJĄCE MIASTO ---');
    pk_spedytor.create_zlecenie(202, 'Warszawa', 'Berlin', 'standard', TRUNC(SYSDATE)+2 + 11/24, 1, 2, 3, 4, 1);
END;
/

BEGIN
    DBMS_OUTPUT.PUT_LINE('--- TEST: KURIER POZA GODZINAMI ---');
    pk_spedytor.create_zlecenie(203, 'Warszawa', 'Kraków', 'standard', TRUNC(SYSDATE)+1 + 23/24, 1, 2, 3, 4, 1);
END;
/

BEGIN
    DBMS_OUTPUT.PUT_LINE('--- TEST: KURIER ZAJĘTY ---');
    pk_spedytor.create_zlecenie(204, 'Warszawa', 'Łódź', 'standard', TRUNC(SYSDATE)+1 + 10/24, 1, 2, 3, 4, 1);
END;
/

BEGIN
    DBMS_OUTPUT.PUT_LINE('--- TEST: CIĘŻKI TOWAR BEZ OZNACZENIA ---');
    pk_administrator.create_towar(99, 'Beton', 100, 1, 500, NULL, NULL);
END;
/

BEGIN
    DBMS_OUTPUT.PUT_LINE('--- TEST: DROGI TOWAR BEZ UBEZPIECZENIA ---');
    pk_administrator.create_towar(100, 'Złoto', 5, 1, 50000, NULL, 'WARTOŚCIOWY');
END;
/

BEGIN
    DBMS_OUTPUT.PUT_LINE('--- TEST: ZŁY TYP DOKUMENTU ---');
    pk_spedytor.add_dokument(99, 'paragon', 100, 101);
END;
/

BEGIN
    DBMS_OUTPUT.PUT_LINE('--- TEST: DATA DOKUMENTU PO TERMINIE ---');
    INSERT INTO dokumenty_ot
    SELECT Dokument_transportowy(98, 'faktura', SYSDATE+10, 100, REF(z))
    FROM zlecenia_ot z 
    WHERE id_zlecenia = 101;
END;
/

ROLLBACK;