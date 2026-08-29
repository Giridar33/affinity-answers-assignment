"""
Product Information Extraction — MDComputers

Scrapes product name and selling price from MDComputers search results
for a user-supplied search term.
"""

import sys
from urllib.parse import quote_plus

import requests
from bs4 import BeautifulSoup

# Some Windows terminals default to a non-UTF-8 codepage and can't print the
# rupee sign (u20B9) that MDComputers uses for prices, so make stdout tolerant.
sys.stdout.reconfigure(encoding="utf-8", errors="replace")

SEARCH_URL_TEMPLATE = "https://mdcomputers.in/index.php?route=product/search&search={query}"

# A browser-like User-Agent is required: MDComputers sits behind Cloudflare
# and blocks/redirects requests that look like they come from a plain script.
REQUEST_HEADERS = {
    "User-Agent": (
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
        "(KHTML, like Gecko) Chrome/120.0 Safari/537.36"
    )
}

REQUEST_TIMEOUT_SECONDS = 15


def build_search_url(search_term):
    """Build the MDComputers search URL for the given search term."""
    return SEARCH_URL_TEMPLATE.format(query=quote_plus(search_term))


def fetch_page(url):
    """Retrieve the HTML for a URL, returning None on failure."""
    try:
        response = requests.get(url, headers=REQUEST_HEADERS, timeout=REQUEST_TIMEOUT_SECONDS)
        response.raise_for_status()
        return response.text
    except requests.RequestException as error:
        print(f"Error: failed to retrieve search results ({error})")
        return None


def extract_selling_price(price_tag):
    """
    Pull the selling price out of a product's <span class="price"> block.

    MDComputers renders a discounted price as a struck-through original price
    (span.del) plus the actual selling price (span.ins .amount). When there's
    no discount, the selling price is just the plain span.amount.
    """
    if price_tag is None:
        return "N/A"

    selling_price_tag = price_tag.select_one("span.ins .amount")
    if selling_price_tag is not None:
        return selling_price_tag.get_text(strip=True)

    regular_price_tag = price_tag.select_one(".amount")
    if regular_price_tag is not None:
        return regular_price_tag.get_text(strip=True)

    return price_tag.get_text(strip=True)


def parse_products(html):
    """Parse the search-results HTML and return a list of {name, price} dicts."""
    soup = BeautifulSoup(html, "html.parser")
    products = []

    for product_node in soup.select("div.product-grid-item"):
        name_tag = product_node.select_one("h3.product-entities-title a")
        if name_tag is None:
            continue

        product_name = name_tag.get_text(strip=True)
        price_tag = product_node.select_one("span.price")
        selling_price = extract_selling_price(price_tag)

        products.append({"name": product_name, "price": selling_price})

    return products


def display_products(products, search_term):
    """Print the extracted products in a clear, aligned table."""
    if not products:
        print(f"No products found for '{search_term}'.")
        return

    name_column_width = max(len(product["name"]) for product in products) + 2

    print(f"\nFound {len(products)} product(s) for '{search_term}':\n")
    print(f"{'Product Name'.ljust(name_column_width)}Selling Price")
    print("-" * (name_column_width + 15))
    for product in products:
        print(f"{product['name'].ljust(name_column_width)}{product['price']}")


def main():
    search_term = input("Enter search term: ").strip()
    if not search_term:
        print("Error: search term cannot be empty.")
        return

    search_url = build_search_url(search_term)
    html = fetch_page(search_url)
    if html is None:
        return

    products = parse_products(html)
    display_products(products, search_term)


if __name__ == "__main__":
    main()
