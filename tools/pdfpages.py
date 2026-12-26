#!/usr/bin/env python3
"""pdfpages.py PDF [CHECK.json]: the page number (from 1) of every named
destination (= heading id) of a PDF printed by Chrome, as JSON.  With
CHECK.json: exit 1 if the pages differ from those (the table of contents
must not have moved anything)."""
import json, sys
from pypdf import PdfReader
r = PdfReader(sys.argv[1])
pages = {k.lstrip('/'): r.get_destination_page_number(v) + 1 for k, v in r.named_destinations.items()}
if len(sys.argv) > 2:
    old = json.load(open(sys.argv[2]))
    bad = [k for k in old if old[k] != pages.get(k)]
    if bad:
        sys.exit('pdfpages: pages moved after the table of contents: %s' % ' '.join(bad[:5]))
else:
    print(json.dumps(pages))
