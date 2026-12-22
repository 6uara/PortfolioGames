@echo off
rem Lanzador de tareas del proyecto. "pyq" sin argumentos muestra la ayuda.
rem Busca Godot en la variable GODOT, y si no en el PATH.
rem Conviene el ejecutable "_console" de Godot: el otro no muestra la salida.
cd /d "%~dp0"
if "%GODOT%"=="" set "GODOT=godot"
"%GODOT%" --headless --no-header --path . -s tools/pyq.gd -- %*
