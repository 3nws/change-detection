#!/usr/bin/env python3

import html5lib  # type: ignore

import requests
import os
import requests
import typing as t
import typer
import re

from bs4 import BeautifulSoup
from typing_extensions import Annotated


session = requests.session()
session.headers.update({ 'User-Agent': 'PostmanRuntime/7.32.3' })

def get_field(url, selector):
    res = session.get(url)
    if res.status_code != 200:
        return
    page = res.content
    soup = BeautifulSoup(page.decode("utf-8"), "html5lib")

    return soup.select_one(selector)


def main(
    url: Annotated[str, typer.Option("-u")],
    cssSelector: Annotated[str, typer.Option("-s")],
    ntfy_topic_url: Annotated[
        t.Optional[str], typer.Option("-t", "--topic-url", help="Topic URL for NTFY")
    ] = None,
):
    field = get_field(url, cssSelector)
    current = ""
    if field is not None:
        current = field.text
        current = re.sub("\s+", " ", current)

    filename = "./last_revision.txt"
    if not os.path.exists(filename):
        open(filename, "w").close()
    with open(filename, "r+") as f:
        last_revision = f.readline()
        if last_revision != current:
            f.seek(0)
            f.write(current)
            f.truncate()
            if ntfy_topic_url is not None:
                session.post(
                    ntfy_topic_url,
                    data=f"""{url} has changed!
                      ----------------------
                      {last_revision}
                      ----------------------
                      ++++++++++++++++++++++
                      {current}
                      ++++++++++++++++++++++
                  """.encode(
                        encoding="utf-8"
                    ),
                    headers={"Title": "Change Detection", "Priority": "4"},
                )


if __name__ == "__main__":
    typer.run(main)
