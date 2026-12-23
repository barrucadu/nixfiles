#!/usr/bin/env python3

import os
import sys
import time
from html.parser import HTMLParser

import requests

DRY_RUN = "--dry-run" in sys.argv


def get_financial_times(url):
    class PriceFinder(HTMLParser):
        def __init__(self):
            HTMLParser.__init__(self)
            self.found = None
            self.isnext = False

        def handle_data(self, data):
            if self.found is not None:
                return

            if data == "Price (GBP)":
                self.isnext = True
            elif self.isnext:
                self.found = data
                self.isnext = False

    r = requests.get(url)
    r.raise_for_status()
    finder = PriceFinder()
    finder.feed(r.text)
    if finder.found is None:
        # ruff: ignore[TRY002]
        raise Exception("could not find price")
    else:
        return finder.found


def get_financial_times_currency(symbol):
    return get_financial_times(
        f"https://markets.ft.com/data/currencies/tearsheet/summary?s={symbol}GBP"
    )


def get_financial_times_fund(isin):
    return get_financial_times(
        f"https://markets.ft.com/data/funds/tearsheet/summary?s={isin}:GBP"
    )


DATE = time.strftime("%Y-%m-%d")

COMMODITIES = [
    ("CAD", get_financial_times_currency),
    ("EUR", get_financial_times_currency),
    ("JPY", get_financial_times_currency),
    ("SEK", get_financial_times_currency),
    ("USD", get_financial_times_currency),
    ("VANEA", "GB00B41XG308", get_financial_times_fund),
    ("VNGSA", "IE00B3X1NT05", get_financial_times_fund),
]

with sys.stdout if DRY_RUN else open(os.environ["PRICE_FILE"], "a") as f:
    print(file=f)

    for commodity in COMMODITIES:
        symbol = commodity[0]
        try:
            rate = commodity[-1](commodity[-2])
            print(f"P {DATE} {symbol} £{rate}", file=f)
        # ruff: ignore[BLE001]
        except Exception as e:
            print(f"; '{symbol}': {e}", file=f)
