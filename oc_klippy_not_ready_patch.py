"""Mainsail no longer stops on "Method not found" while Klipper starts.

Moonraker registers the printer.* methods (printer.info, printer.objects.list...) only after Klipper has told it what it has.
Until then it already says klippy_connected, and answers printer.info with -32601 "Method not found": Mainsail takes it as final
and stays on "Initialization failed". With 503 "Klippy Host not connected" it shows that Klipper is not ready, and tries again.
In memory only, no file of Moonraker is changed; only the printer.* requests that do not exist yet are touched."""
import logging

from moonraker import common


def _find_rpc_class():
    for name in dir(common):
        obj = getattr(common, name, None)
        if isinstance(obj, type) and hasattr(obj, "process_object") and hasattr(obj, "build_error"):
            return obj
    return None


_rpc_cls = _find_rpc_class()

if _rpc_cls is None:
    logging.warning("oc-kalico-update-fix: no JSON-RPC class in moonraker.common, printer.* not patched")
elif not getattr(_rpc_cls.process_object, "_c5_klippy_not_ready", False):
    _original_process_object = _rpc_cls.process_object

    async def _patched_process_object(self, obj, transport):
        method = obj.get("method") if isinstance(obj, dict) else None
        if (
            isinstance(method, str)
            and method.startswith("printer.")
            and obj.get("jsonrpc") == "2.0"
            and method not in self.methods
        ):
            return self.build_error(
                503, "Klippy Host not connected", obj.get("id"), method_name=method
            )
        return await _original_process_object(self, obj, transport)

    _patched_process_object._c5_klippy_not_ready = True
    _rpc_cls.process_object = _patched_process_object
    logging.info("oc-kalico-update-fix: printer.* not registered yet -> 503 (class %s)", _rpc_cls.__name__)


class KlippyNotReadyPatch:
    async def initialize(self):
        pass


def load_component(config):
    return KlippyNotReadyPatch()
