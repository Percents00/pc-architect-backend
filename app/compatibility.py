from math import floor

from fastapi import APIRouter

from .catalog import Database, Selection, TABLES, selected_components

router = APIRouter(prefix="/api/compatibility")


def estimate_power(parts, ram_count):
    """Planning allowances in watts, not measurements of wall power."""
    cpu, gpu = parts.get("cpu"), parts.get("gpu")
    if not cpu or not gpu:
        return None
    budget = {
        "cpu": cpu.get("power_budget_w") or cpu["base_tdp"],
        "gpu": gpu["tdp"],
        "motherboard": 40,
        "ram": max(1, ram_count) * 4,
        "ssd": 8,
        "case": 10,
        "cooler": 5,
    }
    load = sum(budget.values())
    margin = (load + 3) // 4
    return {
        "power_breakdown": budget,
        "estimated_wattage": load,
        "peak_allowance": margin,
        "required_psu_wattage": max(load + margin, gpu["recommended_psu_wattage"]),
    }


def evaluate(parts, ram_count):
    cpu = parts.get("cpu")
    board = parts.get("motherboard")
    gpu = parts.get("gpu")
    ram = parts.get("ram")
    psu = parts.get("psu")
    issues = []

    def conflict(code, message, *slots):
        issues.append({"code": code, "message": message, "slots": list(slots)})

    if cpu and board and cpu["socket"] != board["socket"]:
        conflict("CPU_SOCKET_MISMATCH", "Сокеты процессора и материнской платы не совпадают.", "cpu", "motherboard")
    if cpu and ram and ram["memory_type"] not in cpu["supported_memory_type"].split(", "):
        conflict("CPU_MEMORY_MISMATCH", "Процессор не поддерживает выбранный тип памяти.", "cpu", "ram")
    if board and ram and board["ram_type"] != ram["memory_type"]:
        conflict("BOARD_MEMORY_MISMATCH", "Материнская плата не поддерживает выбранный тип памяти.", "motherboard", "ram")
    if board and ram and ram_count > board["ram_slots_count"]:
        conflict("RAM_SLOTS_EXCEEDED", "Модулей RAM больше, чем слотов на плате.", "motherboard", "ram")

    power = estimate_power(parts, ram_count)
    total_tdp = required = headroom = load_percent = None
    wattage = psu["wattage"] if psu else None
    if power:
        total_tdp = cpu["base_tdp"] + gpu["tdp"]
        required = power["required_psu_wattage"]
        if wattage:
            load_percent = floor(power["estimated_wattage"] * 1000 / wattage + 0.5) / 10
            headroom = round(100 - load_percent, 1)
            if wattage < required:
                conflict("PSU_POWER_INSUFFICIENT", f"Требуется блок питания мощностью от {required} Вт.", "psu")

    missing = [slot for slot in TABLES if slot not in parts]
    status = "incompatible" if issues else "incomplete" if missing else "compatible"
    return {
        "status": status, "is_compatible": status == "compatible", "issues": issues,
        "missing_slots": missing, "total_tdp": total_tdp, "required_psu_wattage": required,
        "estimated_wattage": power["estimated_wattage"] if power else None,
        "power_breakdown": power["power_breakdown"] if power else None,
        "peak_allowance": power["peak_allowance"] if power else None,
        "load_percent": load_percent,
        "psu_wattage": wattage, "headroom_percent": headroom,
    }


@router.post("/check/")
def check_compatibility(body: Selection, db: Database):
    return evaluate(selected_components(db, body.model_dump()), body.ram_count)
