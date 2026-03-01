# System Obsługi Spedycji (Oracle) 🚚

![Oracle](https://img.shields.io/badge/Oracle-F80000?style=for-the-badge&logo=oracle&logoColor=white)
![Architecture](https://img.shields.io/badge/Architecture-ORDBMS-orange?style=for-the-badge)
![PL/SQL](https://img.shields.io/badge/Language-PL%2FSQL-blue?style=for-the-badge)

## 📋 Opis projektu

Projekt realizuje zaawansowany **System Obsługi Spedycji** zaprojektowany w modelu obiektowo-relacyjnym (ORDBMS). System wspiera kompleksowy proces logistyczny — od rejestracji zleceń, przez automatyczne wyznaczanie tras na grafie połączeń sortowni, aż po inteligentne planowanie załadunku pojazdów. Całość logiki biznesowej została zaimplementowana bezpośrednio w silniku bazy danych przy użyciu języka **PL/SQL** oraz zaawansowanych struktur obiektowych.

---

## 🏗️ Struktura Projektu (Zgodnie z wymaganiami)

### 1. Model Obiektowo-Relacyjny
System wykorzystuje zaawansowane funkcje obiektowe Oracle do reprezentacji rzeczywistych encji:
* **Typy obiektowe i metody**: Definicja struktur takich jak `Uzytkownik`, `Pojazd` oraz `Towar` wraz z wbudowaną metodą wyliczania ubezpieczenia.
* **Referencje (REF)**: Relacje między obiektami (np. powiązanie zlecenia z nadawcą, odbiorcą i kurierem) realizowane są za pomocą wskaźników typu `REF`.

### 2. Zaawansowane Kolekcje
Zastosowano nowoczesne typy kolekcji do modelowania złożonych relacji:
* **NESTED TABLE**: Przechowywanie dynamicznej historii zdarzeń (statusów) bezpośrednio w obiekcie zlecenia.
* **VARRAY**: Implementacja list oznaczeń towarów (np. "CIĘŻKI", "CHŁODNIA") o stałym rozmiarze.

### 3. Logistyka i Routing (Grafy)
System posiada wbudowany moduł nawigacyjny oparty na teorii grafów:
* **Sieć Sortowni i Odcinków**: Modelowanie połączeń między miastami jako węzłów i krawędzi grafu logistycznego.
* **Wyznaczanie Trasy**: Automatyczne obliczanie najkrótszej drogi, dystansu i czasu przejazdu na podstawie grafu.

### 4. Inteligentne Algorytmy Załadunku
Implementacja logiki operacyjnej wewnątrz pakietów bazy danych:
* **Algorytm LIFO**: Przy załadunku pojazdu system priorytetyzuje paczki jadące najdalej (ładowane na dno), odrzucając te, które przekraczają limit ładowności.
* **Automatyczna Wycena**: Koszt zlecenia wyliczany jest dynamicznie w oparciu o dystans, wagę towaru, jego wartość oraz wybrane opcje transportowe.

### 5. Bezpieczeństwo i Integralność
* **System Wyzwalaczy (Triggers)**: Automatyczna walidacja unikalności numerów telefonów, godzin pracy kurierów oraz dostępności sortowni w danym mieście.
* **Zarządzanie Rolami**: Podział uprawnień na role Administratora, Spedytora, Kuriera i Klienta poprzez dedykowane pakiety PL/SQL.

---

## 🛠️ Technologie

* **Baza danych:** Oracle Database (Model Obiektowo-Relacyjny).
* **Język logiki:** PL/SQL (Pakiety, Wyzwalacze, Metody obiektowe).
* **Matematyka biznesowa:** Implementacja algorytmu wyceny:
  $$koszt = (dystans \cdot 0.2) + (waga \cdot 0.1) + koszt\_ubezpieczenia + dodatki$$
* **Integralność:** Więzy spójności typu `CHECK` oraz `SCOPE IS` dla tabel obiektowych.

---

## 🚀 Instalacja i Uruchomienie

1. Zaloguj się do bazy danych Oracle (np. przez SQL Developer lub SQL*Plus).
2. Uruchom skrypt główny, aby zainicjalizować strukturę i przeprowadzić testy:
   ```sql
   @projekt_spedycja.sql