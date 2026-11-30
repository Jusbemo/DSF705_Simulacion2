@echo off
setlocal EnableExtensions
REM ==================================================================
REM  Simulacion 2 - Parte B - corre los tres niveles de carga en orden
REM  Uso (desde la raiz del proyecto):   rendimiento\correr_carga.bat
REM  Antes: el servidor tiene que estar arriba en otra terminal
REM         (node sut\servidor.js)
REM  Tarda unos 16 minutos: 3 niveles de 5 minutos + los reportes.
REM ==================================================================
cd /d "%~dp0"

if not defined JMETER set "JMETER=%USERPROFILE%\Downloads\apache-jmeter-5.6.3\bin\jmeter.bat"
if not exist "%JMETER%" (
  echo.
  echo  No encuentro JMeter en: %JMETER%
  echo  Indique donde esta y vuelva a correr, por ejemplo:
  echo    set JMETER=C:\apache-jmeter-5.6.3\bin\jmeter.bat
  exit /b 1
)
if not defined DURACION set "DURACION=300"

curl -sf http://localhost:3000/api/v1/salud >nul 2>nul
if errorlevel 1 (
  echo.
  echo  El servidor no responde en http://localhost:3000
  echo  Levantelo en otra terminal con:  node sut\servidor.js
  exit /b 1
)

call :nivel 10 || exit /b 1
call :nivel 50 || exit /b 1
call :nivel 100 || exit /b 1

echo.
echo ===== Tabla de metricas frente a los umbrales =====
where python >nul 2>nul
if errorlevel 1 (py resumen_metricas.py) else (python resumen_metricas.py)
echo.
echo  Listo. Reportes HTML en rendimiento\resultados\^<N^>vu\reporte\index.html
echo  Resumen en rendimiento\resultados\resumen.md
exit /b 0

:nivel
set "N=%~1"
echo.
echo ===== Nivel de %N% usuarios: rampa %N% s, duracion %DURACION% s =====
if exist "resultados\%N%vu" rmdir /s /q "resultados\%N%vu"
mkdir "resultados\%N%vu"
call "%JMETER%" -n -t plan_campana.jmx -q reporte.properties ^
  -Jusuarios=%N% -Jrampa=%N% -Jduracion=%DURACION% ^
  -l "resultados\%N%vu\resultados.jtl" -j "resultados\%N%vu\jmeter.log" ^
  -e -o "resultados\%N%vu\reporte"
if errorlevel 1 (
  echo  JMeter termino con error en el nivel de %N% usuarios. Revise resultados\%N%vu\jmeter.log
  exit /b 1
)
exit /b 0
