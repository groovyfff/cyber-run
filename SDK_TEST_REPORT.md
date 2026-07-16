# SDK Test Report

Automated checks: 11/11 passed

- [x] index_html_exists
- [x] sdk_script_https
- [x] sdk_async_init
- [x] no_http_urls
- [x] bridge_gameplay_start
- [x] bridge_gameplay_stop
- [x] bridge_loading_events
- [x] bridge_mute_listener
- [x] ad_duplicate_guard
- [x] ad_mute_on_start
- [x] ad_restore_on_finish

After changing the shell to load the external SDK only after `DOMContentLoaded`,
browser probes at both `http://127.0.0.1:8765/index.html` and
`http://localhost:8765/index.html` returned `sdk_state: ready`, no SDK error,
zero page errors, and zero console errors. This removed the intermittent pre-body
`appendChild` exception seen on `localhost`.

The 11 automated checks are code/HTML regression checks. A complete live
CrazyGames ad success/error/duplicate-callback matrix was not executed on-platform.
