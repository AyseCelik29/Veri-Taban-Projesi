@echo off
chcp 65001 > nul
echo ================================================================
echo  Otel Rezervasyon Sistemi - PostgreSQL Veritabani Kurulumu
echo ================================================================
set "PSQL=C:\Program Files\PostgreSQL\18\bin\psql.exe"
if not exist "%PSQL%" (
    where psql >nul 2>nul
    if %errorlevel%==0 (
        set "PSQL=psql"
    ) else (
        echo [HATA] psql.exe bulunamadi! PostgreSQL 18 yolunu kontrol edin.
        pause
        exit /b 1
    )
)

set /p PGUSER=PostgreSQL kullanici adi [postgres]: 
if "%PGUSER%"=="" set "PGUSER=postgres"
set /p PGPASSWORD=PostgreSQL sifresi: 

echo [1/2] otel_rezervasyon_db veritabani olusturuluyor...
"%PSQL%" -U "%PGUSER%" -h localhost -p 5432 -c "DROP DATABASE IF EXISTS otel_rezervasyon_db;"
"%PSQL%" -U "%PGUSER%" -h localhost -p 5432 -c "CREATE DATABASE otel_rezervasyon_db WITH ENCODING 'UTF8';"
if errorlevel 1 (
    echo [HATA] Veritabani olusturulamadi! PostgreSQL servisinin calistigini ve sifrenizi kontrol edin.
    pause
    exit /b 1
)

echo [2/2] Sema, indeksler, trigger'lar, SP/View'lar ve ornek veriler yukleniyor...
"%PSQL%" -U "%PGUSER%" -h localhost -p 5432 -d otel_rezervasyon_db -v ON_ERROR_STOP=1 -f "database\full_setup.sql"
if errorlevel 1 (
    echo [HATA] SQL betigi sirasinda hata olustu!
    pause
    exit /b 1
)

echo.
echo [TAMAM] Kurulum basariyla tamamlandi!
echo Simdi backend'i baslatabilirsiniz (application.properties icinde DB sifrenizi kontrol edin).
pause
