"""Test helpers from the official package (HA 2026.11+) or its predecessor."""

try:
    from pytest_homeassistant.common import MockConfigEntry, async_fire_time_changed
    from pytest_homeassistant.components.recorder.common import async_wait_recording_done
    from pytest_homeassistant.test_util.aiohttp import AiohttpClientMocker, AiohttpClientMockResponse
except ModuleNotFoundError:
    from pytest_homeassistant_custom_component.common import (
        MockConfigEntry,
        async_fire_time_changed,
    )
    from pytest_homeassistant_custom_component.components.recorder.common import (
        async_wait_recording_done,
    )
    from pytest_homeassistant_custom_component.test_util.aiohttp import (
        AiohttpClientMocker,
        AiohttpClientMockResponse,
    )

__all__ = [
    "AiohttpClientMockResponse",
    "AiohttpClientMocker",
    "MockConfigEntry",
    "async_fire_time_changed",
    "async_wait_recording_done",
]
