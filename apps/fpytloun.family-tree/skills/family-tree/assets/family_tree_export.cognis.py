# /// cognis-tool
# description = """Write the family tree as a GEDCOM 5.5.1 file to a backup document. The \
# text comes from the ledger's v_gedcom view, so the same ledger head always gives the same \
# bytes. A new revision is written only when the text changed. Pass target to update an \
# existing backup document (the backup must own it: anything written there by hand is \
# replaced), or omit it to create a new one. Photos and documents stay Cognis files and are \
# not part of the GEDCOM file."""
# side_effects = true
# tools = ["builtin:data_sql", "builtin:artifact_get_content", "builtin:artifact_publish"]
# limits = { wall_seconds = 300, max_calls = 150 }
#
# [parameters]
# type = "object"
# required = ["ledger"]
# additionalProperties = false
# properties.ledger = { type = "string", pattern = "^art_[0-9a-f]{32}$", description = "Family tree ledger lineage ID." }
# properties.target = { type = "string", pattern = "^art_[0-9a-f]{32}$", description = "Backup document (any revision); omit to create one." }
# properties.filename = { type = "string", default = "family-tree.ged", description = "File name of a new backup document." }
#
# [output_schema]
# type = "object"
# required = ["changed", "artifact_id"]
# ///
"""Export the family tree as GEDCOM. The header is the contract.

Also the program of the family-tree backup workflow, which the package fills from this file.
"""

import ast
import os
import shutil
import tempfile

import duckdb

PURPOSE = "fpytloun__family_tree__backup"


async def read_gedcom():
    """The whole text from one ledger revision.

    A query result is capped at about 24 kB, so the text is copied into a session table
    and read from the session's local DuckDB checkpoint instead.
    """
    session = (await cognis.tools.data_sql(open={"ft": inputs["ledger"]})).data["session"]
    try:
        await cognis.tools.data_sql(
            session=session, sql="CREATE TABLE export AS SELECT gedcom FROM ft.v_gedcom_text"
        )
        path = (await cognis.tools.data_sql(session=session, checkpoint=True)).data["db_path"]
        with duckdb.connect(path, read_only=True) as connection:
            (text,) = connection.execute("SELECT gedcom FROM export").fetchone()
    finally:
        await cognis.tools.data_sql(session=session, close=True)
    return text


async def write(text, filename, supersedes):
    """Publish the text as a file: inline text documents stop at 1,000,000 bytes."""
    folder = tempfile.mkdtemp(prefix="family-tree-backup-")
    try:
        path = os.path.join(folder, "family-tree.ged")
        with open(path, "wb") as file:
            file.write(text.encode("utf-8"))
        args = {"path": path, "filename": filename, "mime_type": "text/plain", "purpose": PURPOSE}
        if supersedes is not None:
            args["supersedes"] = supersedes
        published = await cognis.tools.artifact_publish(**args)
    finally:
        shutil.rmtree(folder)
    # artifact_publish answers with a Python dict literal, not JSON.
    return ast.literal_eval(published.text)["artifact_id"]


gedcom = await read_gedcom()
target = inputs.get("target")
if target is None:
    written = await write(gedcom, inputs.get("filename", "family-tree.ged"), None)
    await cognis.emit({"changed": True, "artifact_id": written})
else:
    current = (await cognis.tools.artifact_get_content(artifact_id=target, latest=True)).data
    if current["content"] == gedcom:
        await cognis.emit({"changed": False, "artifact_id": current["artifact_id"]})
    else:
        written = await write(gedcom, current["filename"], current["artifact_id"])
        await cognis.emit({"changed": True, "artifact_id": written})
