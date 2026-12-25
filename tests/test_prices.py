import json
import unittest

from app.refresh_prices import offers


class PriceTests(unittest.TestCase):
    def test_only_available_ruble_offers_with_matching_domain(self):
        item = {"@type": "Offer", "url": "https://www.regard.ru/product/42/test",
                "availability": "https://schema.org/InStock", "price": 14900, "priceCurrency": "RUB"}
        entries = [item, dict(item, price=-3), dict(item, priceCurrency="USD"),
                   dict(item, availability="https://schema.org/OutOfStock"), dict(item, url="https://example.com/")]
        html = '<script type="application/ld+json">' + json.dumps({"items": entries}) + '</script>'
        self.assertEqual(list(offers(html)), [(item["url"], 14900)])
        self.assertEqual(list(offers('<script type="application/ld+json">broken</script>')), [])
