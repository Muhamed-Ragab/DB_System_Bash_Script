#!/usr/bin/env bash

# ================== Strict Mode ==================
set -o errexit
set -o nounset
set -o pipefail
IFS=$'\n\t'

# ================== DB Root ==================
DB_ROOT="$(realpath -m "$HOME/bash_dbms")"
mkdir -p -- "$DB_ROOT"
chmod 700 -- "$DB_ROOT"

# ================== Colors ==================
RED="\e[31m"
GREEN="\e[32m"
YELLOW="\e[33m"
CYAN="\e[36m"
RESET="\e[0m"

clear

while true; do
  echo -e "${CYAN}========== Bash DBMS ==========${RESET}"
  echo "1) Create Database"
  echo "2) List Databases"
  echo "3) Connect to Database"
  echo "4) Delete Database"
  echo "5) Exit"

  read -rt 60 -p "Choose an option: " choice || {
    echo -e "${RED}Timeout. Try again.${RESET}"
    continue
  }

  [[ "$choice" =~ ^[1-5]$ ]] || {
    echo -e "${RED}Please enter a number between 1 and 5.${RESET}"
    continue
  }

  case "$choice" in

    # ================== Create Database ==================
    1)
      read -rp "Enter database name: " dbname
      dbname="${dbname//[[:space:]]/}"

      if [[ -z "$dbname" ]]; then
        echo -e "${RED}Name cannot be empty.${RESET}"
        continue
      fi

      if [[ ! "$dbname" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]]; then
        echo -e "${RED}Invalid database name.${RESET}"
        continue
      fi

      case "$dbname" in
        root|home|bin|etc|usr|var|lib|sys|proc)
          echo -e "${RED}Reserved system name.${RESET}"
          continue
          ;;
      esac

      if [[ -d "$DB_ROOT/$dbname" ]]; then
        echo -e "${YELLOW}Database already exists.${RESET}"
      else
        mkdir -- "$DB_ROOT/$dbname"
        chmod 700 -- "$DB_ROOT/$dbname"
        echo -e "${GREEN}Database created successfully.${RESET}"
      fi
      ;;

    # ================== List Databases ==================
    2)
      echo -e "${CYAN}Available Databases:${RESET}"
      ls -1 -- "$DB_ROOT" 2>/dev/null || echo -e "${YELLOW}No databases found.${RESET}"
      ;;

    # ================== Connect Database (SECURE) ==================
    3)
      read -rp "Enter database name to connect: " dbname
      dbname="${dbname//[[:space:]]/}"

      # Empty check
      if [[ -z "$dbname" ]]; then
        echo -e "${RED}Database name cannot be empty.${RESET}"
        continue
      fi

      # Name validation
      if [[ ! "$dbname" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]]; then
        echo -e "${RED}Invalid database name.${RESET}"
        continue
      fi

      target_dir="$DB_ROOT/$dbname"

      # Must exist
      if [[ ! -d "$target_dir" ]]; then
        echo -e "${RED}Database does not exist.${RESET}"
        continue
      fi

      # Reject symlinks
      if [[ -L "$target_dir" ]]; then
        echo -e "${RED}Refusing to connect to symbolic links.${RESET}"
        continue
      fi

      # Resolve and validate containment
      real_target="$(realpath -m -- "$target_dir")"
      if [[ "$real_target" != "$DB_ROOT/"* ]]; then
        echo -e "${RED}Security violation: invalid database path.${RESET}"
        continue
      fi

      export CURRENT_DB="$real_target"
      bash table.sh
      clear
      ;;

    # ================== Delete Database (SECURE) ==================
    4)
      read -rp "Enter database name to delete: " dbname
      dbname="${dbname//[[:space:]]/}"

      if [[ -z "$dbname" ]]; then
        echo -e "${RED}Invalid name.${RESET}"
        continue
      fi

      if [[ ! "$dbname" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]]; then
        echo -e "${RED}Invalid database name.${RESET}"
        continue
      fi

      target_dir="$DB_ROOT/$dbname"

      if [[ ! -d "$target_dir" ]]; then
        echo -e "${RED}Database not found.${RESET}"
        continue
      fi

      if [[ -L "$target_dir" ]]; then
        echo -e "${RED}Refusing to delete symbolic links.${RESET}"
        continue
      fi

      real_target="$(realpath -m -- "$target_dir")"
      if [[ "$real_target" != "$DB_ROOT/"* ]]; then
        echo -e "${RED}Security violation: invalid path.${RESET}"
        continue
      fi

      read -rp "Are you absolutely sure? (y/n): " confirm
      if [[ "$confirm" == "y" ]]; then
        rm -rf -- "$real_target"
        echo -e "${GREEN}Database deleted safely.${RESET}"
      else
        echo -e "${YELLOW}Deletion canceled.${RESET}"
      fi
      ;;

    # ================== Exit ==================
    5)
      echo -e "${GREEN}Goodbye.${RESET}"
      exit 0
      ;;
  esac
done

