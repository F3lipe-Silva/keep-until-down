#!/usr/bin/env python3
import time
import sys
import os
from appwrite.client import Client
from appwrite.services.tables_db import TablesDB
from appwrite.exception import AppwriteException

DATABASE_ID = "keepuntildown"
ENDPOINT = os.environ.get("APPWRITE_ENDPOINT", "https://api.nozdog.xyz/v1")
PROJECT_ID = os.environ.get("APPWRITE_PROJECT_ID", "6ae61143000585bdedde")
API_KEY = os.environ.get("APPWRITE_API_KEY")
if not API_KEY:
    raise SystemExit("Defina APPWRITE_API_KEY no ambiente antes de executar a migracao.")

client = Client()
client.set_endpoint(ENDPOINT)
client.set_project(PROJECT_ID)
client.set_key(API_KEY)

tables_service = TablesDB(client)

TABLE_DEFINITIONS = [
    {
        "id": "workouts",
        "name": "Workouts",
        "columns": [
            ("varchar", "userId", 64, True, None),
            ("varchar", "workoutId", 64, True, None),
            ("varchar", "title", 128, True, None),
            ("varchar", "date", 64, True, None),
            ("integer", "totalSeconds", None, True, None),
            ("float", "distance", None, False, None),
            ("varchar", "modality", 32, True, None),
            ("varchar", "planTitle", 128, False, None),
            ("boolean", "completedManually", None, False, False),
            ("text", "splits", None, False, None),
            ("mediumtext", "path", None, False, None),
            ("text", "gymExerciseNames", None, False, None),
            ("mediumtext", "gymExerciseDetails", None, False, None),
            ("integer", "intervalsCompleted", None, False, None),
            ("integer", "totalIntervals", None, False, None),
            ("boolean", "deleted", None, False, False),
            ("varchar", "updatedAt", 64, True, None),
        ]
    },
    {
        "id": "gym_sheets",
        "name": "Gym Sheets",
        "columns": [
            ("varchar", "userId", 64, True, None),
            ("varchar", "sheetId", 64, True, None),
            ("varchar", "name", 128, True, None),
            ("integer", "restBetweenSets", None, False, 60),
            ("integer", "restBetweenExercises", None, False, 120),
            ("varchar", "lastCompleted", 64, False, None),
            ("mediumtext", "exercises", None, True, None),
            ("boolean", "deleted", None, False, False),
            ("varchar", "updatedAt", 64, True, None),
        ]
    },
    {
        "id": "gym_exercises",
        "name": "Gym Exercises",
        "columns": [
            ("varchar", "userId", 64, True, None),
            ("varchar", "exerciseId", 64, True, None),
            ("varchar", "name", 128, True, None),
            ("varchar", "muscleGroup", 64, True, None),
            ("text", "description", None, False, None),
            ("varchar", "type", 32, False, "gym"),
            ("varchar", "difficulty", 32, False, "Geral"),
            ("varchar", "equipment", 64, False, "Nenhum"),
            ("boolean", "isCustom", None, False, True),
            ("boolean", "deleted", None, False, False),
            ("varchar", "updatedAt", 64, True, None),
        ]
    },
    {
        "id": "gym_history",
        "name": "Gym History",
        "columns": [
            ("varchar", "userId", 64, True, None),
            ("varchar", "sessionId", 64, True, None),
            ("varchar", "sheetId", 64, False, None),
            ("varchar", "sheetName", 128, True, None),
            ("varchar", "date", 64, True, None),
            ("integer", "durationSeconds", None, True, None),
            ("mediumtext", "performedExercises", None, True, None),
            ("text", "notes", None, False, None),
            ("boolean", "deleted", None, False, False),
            ("varchar", "updatedAt", 64, True, None),
        ]
    },
    {
        "id": "nutrition_profile",
        "name": "Nutrition Profile",
        "columns": [
            ("varchar", "userId", 64, True, None),
            ("float", "weightKg", None, False, None),
            ("float", "heightCm", None, False, None),
            ("integer", "age", None, False, None),
            ("varchar", "gender", 16, False, None),
            ("varchar", "activityLevel", 32, False, None),
            ("varchar", "goalType", 32, False, None),
            ("float", "targetCalories", None, False, None),
            ("float", "targetProtein", None, False, None),
            ("float", "targetCarbs", None, False, None),
            ("float", "targetFat", None, False, None),
            ("varchar", "updatedAt", 64, True, None),
        ]
    },
    {
        "id": "nutrition_meals",
        "name": "Nutrition Meals",
        "columns": [
            ("varchar", "userId", 64, True, None),
            ("varchar", "mealKey", 64, True, None),
            ("varchar", "day", 16, True, None),
            ("varchar", "slot", 32, True, None),
            ("varchar", "recipeId", 64, True, None),
            ("integer", "portions", None, False, 1),
            ("text", "note", None, False, None),
            ("boolean", "deleted", None, False, False),
            ("varchar", "updatedAt", 64, True, None),
        ]
    },
    {
        "id": "nutrition_recipes",
        "name": "Nutrition Recipes",
        "columns": [
            ("varchar", "userId", 64, True, None),
            ("varchar", "recipeId", 64, True, None),
            ("varchar", "name", 128, True, None),
            ("text", "instructions", None, False, None),
            ("integer", "servings", None, False, 1),
            ("integer", "preparationMinutes", None, False, 0),
            ("float", "calories", None, False, None),
            ("float", "proteinGrams", None, False, None),
            ("float", "carbsGrams", None, False, None),
            ("float", "fatGrams", None, False, None),
            ("mediumtext", "ingredients", None, True, None),
            ("boolean", "deleted", None, False, False),
            ("varchar", "updatedAt", 64, True, None),
        ]
    },
    {
        "id": "nutrition_custom_items",
        "name": "Nutrition Custom Items",
        "columns": [
            ("varchar", "userId", 64, True, None),
            ("varchar", "itemKey", 64, True, None),
            ("varchar", "name", 128, True, None),
            ("varchar", "category", 64, False, "Outros"),
            ("varchar", "defaultUnit", 16, False, "g"),
            ("float", "defaultQuantity", None, False, 100.0),
            ("float", "calories", None, False, None),
            ("float", "proteinGrams", None, False, None),
            ("float", "carbsGrams", None, False, None),
            ("float", "fatGrams", None, False, None),
            ("boolean", "deleted", None, False, False),
            ("varchar", "updatedAt", 64, True, None),
        ]
    },
    {
        "id": "shoes",
        "name": "Shoes",
        "columns": [
            ("varchar", "userId", 64, True, None),
            ("varchar", "shoeId", 64, True, None),
            ("varchar", "name", 128, True, None),
            ("varchar", "brand", 64, True, None),
            ("float", "totalDistanceKm", None, False, 0.0),
            ("float", "maxDistanceKm", None, False, 600.0),
            ("boolean", "isRetired", None, False, False),
            ("boolean", "deleted", None, False, False),
            ("varchar", "updatedAt", 64, True, None),
        ]
    },
    {
        "id": "weekly_routine",
        "name": "Weekly Routine",
        "columns": [
            ("varchar", "userId", 64, True, None),
            ("integer", "dayOfWeek", None, True, None),
            ("varchar", "focus", 64, True, None),
            ("boolean", "isRestDay", None, False, False),
            ("varchar", "planTitle", 128, False, None),
            ("text", "notes", None, False, None),
            ("varchar", "updatedAt", 64, True, None),
        ]
    },
    {
        "id": "user_profile",
        "name": "User Profile",
        "columns": [
            ("varchar", "userId", 64, True, None),
            ("varchar", "name", 128, True, None),
            ("text", "bio", None, False, None),
            ("integer", "level", None, False, 1),
            ("integer", "xp", None, False, 0),
            ("varchar", "avatarPath", 256, False, None),
            ("varchar", "updatedAt", 64, True, None),
        ]
    },
    {
        "id": "goals",
        "name": "Goals",
        "columns": [
            ("varchar", "userId", 64, True, None),
            ("float", "weeklyGoalKm", None, False, 0.0),
            ("integer", "weeklyTrainingDays", None, False, 4),
            ("varchar", "updatedAt", 64, True, None),
        ]
    },
    {
        "id": "custom_plans",
        "name": "Custom Plans",
        "columns": [
            ("varchar", "userId", 64, True, None),
            ("varchar", "planId", 64, True, None),
            ("varchar", "title", 128, True, None),
            ("text", "description", None, False, None),
            ("varchar", "level", 32, False, None),
            ("integer", "weeksCount", None, False, None),
            ("mediumtext", "sessions", None, True, None),
            ("boolean", "deleted", None, False, False),
            ("varchar", "updatedAt", 64, True, None),
        ]
    }
]

def wait_for_table_ready(table_id):
    for _ in range(30):
        try:
            table = tables_service.get_table(DATABASE_ID, table_id)
            all_ready = True
            for col in table.columns:
                if col.status != 'available':
                    all_ready = False
                    break
            if all_ready:
                return table
        except Exception:
            pass
        time.sleep(0.5)
    return tables_service.get_table(DATABASE_ID, table_id)

def main():
    print(f"Connecting to Appwrite at {ENDPOINT}...")
    existing_tables = {}
    res = tables_service.list_tables(DATABASE_ID)
    for t in res.tables:
        existing_tables[t.id] = t
    print(f"Found {len(existing_tables)} existing tables: {list(existing_tables.keys())}")

    for tdef in TABLE_DEFINITIONS:
        tid = tdef["id"]
        tname = tdef["name"]
        print(f"\nProcessing table: {tid} ({tname})...")

        if tid not in existing_tables:
            try:
                table = tables_service.create_table(
                    database_id=DATABASE_ID,
                    table_id=tid,
                    name=tname,
                    permissions=["create(\"users\")"],
                    row_security=True,
                    enabled=True
                )
                print(f"  Created table '{tid}'")
            except AppwriteException as e:
                print(f"  Error creating table '{tid}': {e}")
                continue
        else:
            # Update permissions and rowSecurity if needed
            try:
                tables_service.update_table(
                    database_id=DATABASE_ID,
                    table_id=tid,
                    name=tname,
                    permissions=["create(\"users\")"],
                    row_security=True
                )
            except Exception as e:
                pass

        table = wait_for_table_ready(tid)
        existing_cols = {col.key: col for col in table.columns}

        for col_def in tdef["columns"]:
            ctype, ckey, csize, creq, cdef = col_def
            if ckey in existing_cols:
                continue

            print(f"  Adding column {ckey} ({ctype})...")
            try:
                if ctype == "varchar":
                    tables_service.create_varchar_column(
                        database_id=DATABASE_ID,
                        table_id=tid,
                        key=ckey,
                        size=csize,
                        required=creq,
                        default=cdef
                    )
                elif ctype == "text":
                    tables_service.create_text_column(
                        database_id=DATABASE_ID,
                        table_id=tid,
                        key=ckey,
                        required=creq,
                        default=cdef
                    )
                elif ctype == "mediumtext":
                    tables_service.create_mediumtext_column(
                        database_id=DATABASE_ID,
                        table_id=tid,
                        key=ckey,
                        required=creq,
                        default=cdef
                    )
                elif ctype == "integer":
                    tables_service.create_integer_column(
                        database_id=DATABASE_ID,
                        table_id=tid,
                        key=ckey,
                        required=creq,
                        default=cdef
                    )
                elif ctype == "float":
                    tables_service.create_float_column(
                        database_id=DATABASE_ID,
                        table_id=tid,
                        key=ckey,
                        required=creq,
                        default=cdef
                    )
                elif ctype == "boolean":
                    tables_service.create_boolean_column(
                        database_id=DATABASE_ID,
                        table_id=tid,
                        key=ckey,
                        required=creq,
                        default=cdef
                    )
                # Small wait to prevent queue congestions
                time.sleep(0.3)
            except AppwriteException as e:
                print(f"    Error adding column {ckey}: {e.message}")

        wait_for_table_ready(tid)
        print(f"  Table '{tid}' ready with columns.")

    print("\nAll tables processed successfully!")

if __name__ == "__main__":
    main()
