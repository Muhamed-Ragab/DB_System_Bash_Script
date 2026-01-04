
#!/usr/bin/env bash

# Ensure database is selected
cd "$CURRENT_DB" || {
  echo "No database selected"
  exit 1
}

# Colors
RED="\e[31m"
GREEN="\e[32m"
YELLOW="\e[33m"
CYAN="\e[36m"
RESET="\e[0m"

clear

while true; do
  echo -e "${CYAN}====== Table Menu (DB: $(basename "$CURRENT_DB")) ======${RESET}"
  echo "1) Create Table"
  echo "2) List Tables"
  echo "3) Drop Table"
  echo "4) Insert Row"
  echo "5) Show Data"
  echo "6) Delete Row"
  echo "7) Update Cell"
  echo "8) Exit"

  read -rt 60 -p "Choose an option: " choice || {
    echo -e "${RED}Timeout.${RESET}"
    continue
  }

  [[ ! "$choice" =~ ^[1-8]$ ]] && echo -e "${RED}Invalid choice.${RESET}" && continue

  case $choice in

  # ================= CREATE TABLE =================
 1)
      read -rp "Table name: " tname

      if [[ -z "$tname" || ! "$tname" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]]; then
        echo -e "${RED}Invalid table name.${RESET}"
        continue
      fi

      if [[ -f "$tname.data" ]]; then
        echo -e "${YELLOW}Table already exists.${RESET}"
        continue
      fi

      read -rp "Number of columns: " cols
      [[ ! "$cols" =~ ^[1-9][0-9]*$ ]] && echo -e "${RED}Invalid number.${RESET}" && continue

      echo "id:Int:PK" > "$tname.meta"

      for ((i=1; i<=cols; i++)); do
        read -rp "Column $i name: " cname
        read -rp "Type (Int/String): " ctype

        if [[ ! "$cname" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]]; then
          echo -e "${RED}Invalid column name.${RESET}"
          rm -f "$tname.meta"
          continue 2
        fi

        if [[ "$ctype" != "Int" && "$ctype" != "String" ]]; then
          echo -e "${RED}Invalid data type.${RESET}"
          rm -f "$tname.meta"
          continue 2
        fi

        echo "$cname:$ctype" >> "$tname.meta"
      done

      touch "$tname.data"
      echo -e "${GREEN}Table created successfully.${RESET}"
      ;;

  # ================= LIST TABLES =================
  2)
    ls *.data 2>/dev/null | sed 's/.data//' || echo -e "${YELLOW}No tables found.${RESET}"
    ;;

  # ================= DROP TABLE =================
  3)
    read -rp "Table name: " tname
    [[ ! -f "$tname.data" ]] && {
      echo -e "${RED}Table not found.${RESET}"
      continue
    }

    read -rp "Confirm delete (y/n): " c
    [[ "$c" == "y" ]] && {
      rm -f "$tname.data" "$tname.meta"
      echo -e "${GREEN}Table deleted.${RESET}"
    }
    ;;

  # ================= INSERT ROW =================
  4)
      read -rp "Table name: " tname
      [[ ! -f "$tname.data" ]] && echo -e "${RED}Table not found.${RESET}" && continue

      mapfile -t meta < "$tname.meta"

      read -rp "Primary key (id): " pk
      [[ ! "$pk" =~ ^[0-9]+$ ]] && echo -e "${RED}PK must be integer.${RESET}" && continue
      grep -q "^$pk|" "$tname.data" && echo -e "${RED}Duplicate PK.${RESET}" && continue

      row="$pk"
      for ((i=1; i<${#meta[@]}; i++)); do
        col="${meta[i]%%:*}"
        type="${meta[i]##*:}"
        read -rp "$col ($type): " val

        if [[ "$type" == "Int" && ! "$val" =~ ^[0-9]+$ ]]; then
          echo -e "${RED}Invalid integer.${RESET}"
          continue 2
        fi

        row+="|$val"
      done

      echo "$row" >> "$tname.data"
      echo -e "${GREEN}Row inserted.${RESET}"
      ;;
  # ================= SHOW DATA =================
  5)
    read -rp "Table name: " tname
    [[ ! -f "$tname.data" ]] && echo -e "${RED}Table not found.${RESET}" && continue
    column -t -s '|' "$tname.data"
    ;;

  # ================= DELETE ROW =================
  6)
   read -rp "Table name: " tname
[[ ! -f "$tname.data" ]] && echo -e "${RED}Table not found.${RESET}" && continue

echo -e "${CYAN}Table Data:${RESET}"
column -t -s '|' "$tname.data"

echo
read -rp "Do you want to delete this table? (y/n): " confirm

if [[ "$confirm" == "y" ]]; then
  rm -f "$tname.data" "$tname.meta"
  echo -e "${GREEN}Table deleted successfully.${RESET}"
else
  echo -e "${YELLOW}Table not deleted.${RESET}"
fi
;;

  # ================= UPDATE CELL =================
  7)
    read -rp "Table name: " tname
    [[ ! -f "$tname.data" ]] && echo -e "${RED}Table not found.${RESET}" && continue

    read -rp "PK: " pk
    grep -q "^$pk|" "$tname.data" || {
      echo -e "${RED}PK not found.${RESET}"
      continue
    }

    read -rp "Column number (>=2): " col
    cols_count=$(wc -l < "$tname.meta")

    [[ ! "$col" =~ ^[2-9][0-9]*$ || "$col" -gt "$cols_count" ]] && {
      echo -e "${RED}Invalid column number.${RESET}"
      continue
    }

    col_name=$(sed -n "${col}p" "$tname.meta" | cut -d':' -f1)
ctype=$(sed -n "${col}p" "$tname.meta" | cut -d':' -f2)

read -rp "New value for $col_name: " newval


    [[ "$newval" == *"|"* ]] && {
      echo -e "${RED}| not allowed.${RESET}"
      continue
    }

    [[ "$ctype" == "Int" && ! "$newval" =~ ^[0-9]+$ ]] && {
      echo -e "${RED}Invalid integer.${RESET}"
      continue
    }

    awk -F'|' -v pk="$pk" -v c="$col" -v nv="$newval" 'BEGIN{OFS="|"}
      $1==pk {$c=nv} {print}' "$tname.data" > .tmp && mv .tmp "$tname.data"

    echo -e "${GREEN}Cell updated.${RESET}"
    ;;

  # ================= EXIT =================
  8)
    exit 0
    ;;
  esac
done
