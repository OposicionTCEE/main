#!/bin/bash
# Instala lo que usa la Mesa de la app TCEE para guardar las marcas en el mismo PDF, como Acrobat (main/APP.md §21):
# PyMuPDF en su propio entorno de Python (~/.tcee/mesa, unos 60 MB). Lo llama instalar_app.sh; se puede repetir: si ya está, se salta.
# Uso: bash main/scripts/instalar_mesa.sh

VENV="$HOME/.tcee/mesa"
mkdir -p "$HOME/.tcee"

if [ -x "$VENV/bin/python" ] && "$VENV/bin/python" -c "import pymupdf" >/dev/null 2>&1; then
  echo "✓ PyMuPDF ya instalado (guardar las marcas en el PDF)"
  exit 0
fi

echo "Instalando PyMuPDF, para guardar las marcas en el mismo PDF (~60 MB)…"
rm -rf "$VENV"
if ! /usr/bin/python3 -m venv "$VENV" >/dev/null 2>&1 || ! "$VENV/bin/pip" install -q --upgrade pip pymupdf >/dev/null 2>&1 \
   || ! "$VENV/bin/python" -c "import pymupdf" >/dev/null 2>&1; then
  echo "Con el Python del Mac no ha funcionado; pruebo con el de Homebrew…"
  rm -rf "$VENV"
  BREW=""; for d in /opt/homebrew/bin /usr/local/bin; do [ -x "$d/brew" ] && BREW="$d/brew"; done
  [ -z "$BREW" ] && { echo "❌ No se pudo instalar PyMuPDF y falta Homebrew para probar de otra forma. Copia a Claude lo que pone arriba."; exit 1; }
  "$BREW" list python@3.12 >/dev/null 2>&1 || "$BREW" install python@3.12 || { echo "❌ No se pudo instalar Python 3.12."; exit 1; }
  PY="$("$BREW" --prefix python@3.12)/bin/python3.12"
  "$PY" -m venv "$VENV" && "$VENV/bin/pip" install -q --upgrade pip pymupdf \
    || { echo "❌ No se pudo instalar PyMuPDF. Copia a Claude lo que pone arriba."; exit 1; }
fi
echo "✓ PyMuPDF instalado ($("$VENV/bin/python" -c 'import pymupdf; print(pymupdf.VersionBind)' 2>/dev/null))"
