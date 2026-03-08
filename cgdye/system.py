"""System-level helpers for cgdye N-component pipelines."""

from pathlib import Path


def fixed_components(system):
    """Return list of component names with role 'fixed'."""
    comps = system.get("components", {})
    return [name for name, spec in comps.items() if spec.get("role") == "fixed"]


def mobile_components(system):
    """Return list of component names with role 'mobile'."""
    comps = system.get("components", {})
    return [name for name, spec in comps.items() if spec.get("role") == "mobile"]


def component_role(system, name):
    """Return role ('fixed' or 'mobile') for a component, or None if not found."""
    spec = system.get("components", {}).get(name, {})
    return spec.get("role")


def derive_system_name(*mol2_paths):
    """Derive system name from MOL2 file stems.

    Example: ('cx4.mol2', 'atto655.mol2') -> 'cx4_atto655'
    """
    stems = [Path(p).stem for p in mol2_paths]
    return "_".join(stems)


def fixed_component(system):
    """Return the single fixed component name, or None if not uniquely defined."""
    fixed = fixed_components(system)
    if len(fixed) == 1:
        return fixed[0]
    return None


def find_group_for_component(system, component_name, group_suffix):
    """Find a group name like '{component_name}_{group_suffix}' in the system.

    Returns the group name if found, None otherwise.
    """
    groups = system.get("groups", {})
    target = f"{component_name}_{group_suffix}"
    return target if target in groups else None
