import os
import json
import sqlite3
import re
import html
import argparse

# 💡 현재 스크립트 위치 기준 경로 자동 설정
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
JSON_FOLDER_PATH = os.path.join(BASE_DIR, "base_word")
OUTPUT_DB_PATH = os.path.abspath(os.path.join(BASE_DIR, "..", "korean_dictionary.db"))

DB_VERSION = 4


def as_list(value):
    if value is None:
        return []
    return value if isinstance(value, list) else [value]


def feature_value(container, attribute):
    if not isinstance(container, dict):
        return None

    features = container.get('feat')
    for feature in as_list(features):
        if isinstance(feature, dict) and feature.get('att') == attribute:
            return feature.get('val')
    return None


def clean_text(value):
    if not isinstance(value, str):
        return ''
    return html.unescape(value).strip()


def clean_word(value):
    return re.sub(r'[^가-힣]', '', clean_text(value))

def init_db(db_path):
    if os.path.exists(db_path):
        os.remove(db_path)
    
    os.makedirs(os.path.dirname(db_path), exist_ok=True)
    conn = sqlite3.connect(db_path)
    cursor = conn.cursor()
    
    cursor.execute("""
        CREATE TABLE words (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            word TEXT NOT NULL,
            part_of_speech TEXT NOT NULL DEFAULT '',
            homonym_number TEXT NOT NULL DEFAULT '',
            UNIQUE(word, part_of_speech, homonym_number)
        )
    """)
    cursor.execute("""
        CREATE TABLE senses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            word_id INTEGER NOT NULL,
            sense_order INTEGER NOT NULL,
            definition TEXT NOT NULL,
            examples TEXT NOT NULL DEFAULT '[]',
            UNIQUE(word_id, sense_order, definition),
            FOREIGN KEY(word_id) REFERENCES words(id) ON DELETE CASCADE
        )
    """)
    cursor.execute("CREATE INDEX IF NOT EXISTS idx_word ON words(word)")
    cursor.execute("CREATE INDEX IF NOT EXISTS idx_sense_word ON senses(word_id, sense_order)")
    cursor.execute(f"PRAGMA user_version = {DB_VERSION}")
    conn.commit()
    return conn

def extract_entries(data):
    lexicon = data.get('LexicalResource', {}).get('Lexicon', {})
    entries = {}

    for lexical_entry in as_list(lexicon.get('LexicalEntry')):
        word = clean_word(feature_value(lexical_entry.get('Lemma'), 'writtenForm'))
        if len(word) < 2:
            continue

        part_of_speech = clean_text(feature_value(lexical_entry, 'partOfSpeech'))
        homonym_number = clean_text(feature_value(lexical_entry, 'homonym_number'))
        entry_key = (word, part_of_speech, homonym_number)
        senses = entries.setdefault(entry_key, {})

        for position, sense in enumerate(as_list(lexical_entry.get('Sense')), 1):
            definition = clean_text(feature_value(sense, 'definition'))
            if not definition:
                continue

            try:
                sense_order = int(sense.get('val', position))
            except (TypeError, ValueError):
                sense_order = position

            sense_key = (sense_order, definition)
            examples = senses.setdefault(sense_key, [])
            for example_group in as_list(sense.get('SenseExample')):
                example = clean_text(feature_value(example_group, 'example'))
                if example and example not in examples:
                    examples.append(example)

    return entries


def process_json_file(file_path):
    with open(file_path, 'r', encoding='utf-8') as source:
        return extract_entries(json.load(source))


def build_database(json_folder, output_path):
    json_files = sorted(
        name for name in os.listdir(json_folder) if name.endswith('.json')
    )
    if not json_files:
        raise ValueError(f"JSON 파일을 찾을 수 없습니다: {json_folder}")

    all_entries = {}
    for index, file_name in enumerate(json_files, 1):
        file_path = os.path.join(json_folder, file_name)
        extracted = process_json_file(file_path)
        for entry_key, entry_senses in extracted.items():
            senses = all_entries.setdefault(entry_key, {})
            for sense_key, examples in entry_senses.items():
                stored_examples = senses.setdefault(sense_key, [])
                for example in examples:
                    if example not in stored_examples:
                        stored_examples.append(example)
        print(f"[{index}/{len(json_files)}] {file_name}: {len(extracted)}개 표제어 처리")

    conn = init_db(output_path)
    cursor = conn.cursor()
    word_rows = [(*entry_key,) for entry_key in all_entries]
    cursor.executemany(
        "INSERT OR IGNORE INTO words (word, part_of_speech, homonym_number) VALUES (?, ?, ?)",
        word_rows,
    )

    word_ids = {
        (word, part_of_speech, homonym_number): word_id
        for word_id, word, part_of_speech, homonym_number in cursor.execute(
            "SELECT id, word, part_of_speech, homonym_number FROM words"
        )
    }
    sense_rows = []
    for entry_key, senses in all_entries.items():
        word_id = word_ids[entry_key]
        for (sense_order, definition), examples in senses.items():
            sense_rows.append((
                word_id,
                sense_order,
                definition,
                json.dumps(examples, ensure_ascii=False),
            ))

    cursor.executemany(
        "INSERT OR IGNORE INTO senses (word_id, sense_order, definition, examples) VALUES (?, ?, ?, ?)",
        sense_rows,
    )
    conn.commit()
    counts = cursor.execute(
        "SELECT (SELECT COUNT(*) FROM words), (SELECT COUNT(*) FROM senses)"
    ).fetchone()
    conn.close()
    print(f"DB 생성 완료: {output_path}")
    print(f"표제어 항목 {counts[0]}개, 뜻풀이 {counts[1]}개")


def main():
    parser = argparse.ArgumentParser(description="한국어기초사전 LMF JSON을 SQLite로 변환합니다.")
    parser.add_argument("--source-dir", default=JSON_FOLDER_PATH)
    parser.add_argument("--output", default=OUTPUT_DB_PATH)
    args = parser.parse_args()
    build_database(args.source_dir, args.output)


if __name__ == "__main__":
    main()