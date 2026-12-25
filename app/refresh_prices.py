"""Refresh Russian shop offers on demand, with no external requests in API handlers."""
import argparse
import json
import os
import re
import sys
import time
from urllib.error import HTTPError, URLError
from urllib.request import urlopen

LISTINGS = (
    "catalog/1001/processory", "catalog/1000/materinskie-platy", "catalog/1013/videokarty",
    "catalog/1010/operativnaya-pamyat", "catalog/1015/nakopiteli-ssd", "catalog/1225/bloki-pitaniya",
    "catalog/1032/korpusa", "catalog/5162/kulery-dlya-processorov",
    "catalog/brand/amd", "catalog/brand/fractal-design", "catalog/brand/deepcool",
    "catalog/brand/msi", "catalog/brand/seasonic", "catalog/brand/palit",
    "reciept/34889797/videokarty-palit-geforce-rtx-5050", "reciept/7823231/videokarty-geforce-rtx-30xx",
)


def offers(html):
    def visit(node):
        if isinstance(node, list):
            for entry in node:
                yield from visit(entry)
        elif isinstance(node, dict):
            if node.get("@type") == "Offer":
                url, price = node.get("url"), node.get("price")
                if (isinstance(url, str) and url.startswith("https://www.regard.ru/product/")
                        and node.get("priceCurrency") == "RUB"
                        and node.get("availability") == "https://schema.org/InStock"
                        and type(price) is int and 0 < price < 10_000_000):
                    yield url, price
            else:
                for value in node.values():
                    yield from visit(value)

    for data in re.findall(r'<script[^>]*application/ld\+json[^>]*>(.*?)</script>', html, re.S | re.I):
        try:
            yield from visit(json.loads(data))
        except json.JSONDecodeError:
            continue


def collect():
    prices = {}
    for path in LISTINGS:
        try:
            with urlopen("https://www.regard.ru/" + path, timeout=15) as page:
                html = page.read(5_000_000).decode("utf-8")
            prices.update(offers(html))
        except (URLError, TimeoutError, UnicodeError) as error:
            print(path, error)
            if isinstance(error, HTTPError) and error.code in (403, 429):
                break
        time.sleep(1)
    return prices


def main():
    import psycopg

    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--apply", action="store_true", help="Записать совпавшие цены в БД")
    cli.add_argument("--stdin", action="store_true", help="Прочитать свежие HTML-страницы из stdin")
    args = cli.parse_args()
    prices = dict(offers(sys.stdin.read())) if args.stdin else collect()
    if not prices:
        raise SystemExit("Нет доступных предложений. База не изменена.")
    with psycopg.connect(os.environ["DATABASE_URL"]) as db:
        rows = db.execute("SELECT price_url, price_rub FROM component_prices").fetchall()
        found = [(prices[url], url) for url, old in rows if url in prices]
        for url, old in rows:
            if url in prices and prices[url] != old:
                print(f"{old} → {prices[url]} ₽  {url}")
        if args.apply:
            with db.cursor() as cursor:
                cursor.executemany(
                    "UPDATE component_prices SET price_rub = %s, "
                    "price_checked_at = (now() AT TIME ZONE 'Europe/Moscow')::date WHERE price_url = %s",
                    found,
                )
        print(f"Совпало {len(found)} из {len(rows)}. " + ("Цены записаны." if args.apply else "Предпросмотр."))


if __name__ == "__main__":
    main()
