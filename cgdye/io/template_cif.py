#!/usr/bin/env python
"""Read/write cgdye feature templates in mmCIF format."""

import os

import ihm.format


class _BaseHandler:
    not_in_file = object()
    omitted = object()
    unknown = object()


def _as_str(v, h):
    if v in (h.not_in_file, h.omitted, h.unknown):
        return None
    return str(v)


def _as_int(v, h):
    s = _as_str(v, h)
    return None if s is None else int(s)


def _as_bool(v, h):
    s = _as_str(v, h)
    if s is None:
        return None
    return s.upper() in {"1", "YES", "TRUE"}


def read_cgdye_template(path):
    template = {
        "name": os.path.splitext(os.path.basename(path))[0],
        "features": {},
        "impropers": [],
    }

    class TemplateH(_BaseHandler):
        def __call__(self, name):
            n = _as_str(name, self)
            if n:
                template["name"] = n

    class FeatureH(_BaseHandler):
        def __call__(self, feature_id, rb, md_fixed, feature_type, region_color):
            fid = _as_str(feature_id, self)
            if not fid:
                return
            template["features"].setdefault(
                fid,
                {
                    "rb": False,
                    "md_fixed": False,
                    "feature_type": "dof",
                    "region_color": None,
                    "atoms": [],
                },
            )
            rbv = _as_bool(rb, self)
            mdv = _as_bool(md_fixed, self)
            ftv = _as_str(feature_type, self)
            rcv = _as_str(region_color, self)
            if rbv is not None:
                template["features"][fid]["rb"] = rbv
            if mdv is not None:
                template["features"][fid]["md_fixed"] = mdv
            if ftv is not None:
                template["features"][fid]["feature_type"] = ftv
            if rcv is not None and rcv != ".":
                template["features"][fid]["region_color"] = rcv

    class FeatureAtomH(_BaseHandler):
        def __call__(self, feature_id, atom_name, occurrence):
            fid = _as_str(feature_id, self)
            anm = _as_str(atom_name, self)
            occ = _as_int(occurrence, self)
            if not fid or not anm:
                return
            template["features"].setdefault(
                fid,
                {
                    "rb": False,
                    "md_fixed": False,
                    "feature_type": "dof",
                    "region_color": None,
                    "atoms": [],
                },
            )
            template["features"][fid]["atoms"].append(
                {
                    "name": anm,
                    "occurrence": 1 if occ is None else occ,
                }
            )

    class ImproperH(_BaseHandler):
        def __call__(self, center_atom, type):
            ca = _as_str(center_atom, self)
            it = _as_str(type, self)
            if not ca or not it:
                return
            template["impropers"].append(
                {
                    "center_atom": ca,
                    "type": it,
                }
            )

    handlers = {
        "_cgdye_template": TemplateH(),
        "_cgdye_feature": FeatureH(),
        "_cgdye_feature_atom": FeatureAtomH(),
        "_cgdye_improper": ImproperH(),
    }

    with open(path) as fh:
        r = ihm.format.CifReader(fh, handlers)
        r.read_file()

    return template


def write_cgdye_template(path, template):
    with open(path, "w") as out:
        w = ihm.format.CifWriter(out)
        w.start_block(template.get("name", "cgdye_template"))

        with w.category("_cgdye_template") as c:
            c.write(name=template.get("name", "cgdye_template"))

        with w.loop(
            "_cgdye_feature",
            ["feature_id", "feature_type", "rb", "md_fixed", "region_color"],
        ) as l:
            for fid, spec in template.get("features", {}).items():
                l.write(
                    feature_id=fid,
                    feature_type=spec.get("feature_type", "dof"),
                    rb="YES" if spec.get("rb", False) else "NO",
                    md_fixed="YES" if spec.get("md_fixed", False) else "NO",
                    region_color=spec.get("region_color") or ".",
                )

        with w.loop(
            "_cgdye_feature_atom",
            ["feature_id", "atom_name", "occurrence"],
        ) as l:
            for fid, spec in template.get("features", {}).items():
                for a in spec.get("atoms", []):
                    l.write(
                        feature_id=fid,
                        atom_name=a.get("name"),
                        occurrence=int(a.get("occurrence", 1)),
                    )

        if template.get("impropers"):
            with w.loop(
                "_cgdye_improper",
                ["center_atom", "type"],
            ) as l:
                for imp in template["impropers"]:
                    l.write(
                        center_atom=imp.get("center_atom"),
                        type=imp.get("type"),
                    )


def region_features(template):
    """Return dict of {feature_id: region_color} for features with non-null region_color."""
    out = {}
    for fid, spec in template.get("features", {}).items():
        rc = spec.get("region_color")
        if rc:
            out[fid] = rc
    return out


def flex_features(template):
    """Return list of feature IDs that are DOF features with no rb/md_fixed (i.e., flex)."""
    out = []
    for fid, spec in template.get("features", {}).items():
        if (
            spec.get("feature_type") == "dof"
            and not spec.get("rb")
            and not spec.get("md_fixed")
        ):
            out.append(fid)
    return out
