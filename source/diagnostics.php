<?php
/* This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * Copyright (c) 2024-2026, Peter Laszlo
 */

$script = '/usr/local/emhttp/plugins/autotweak/scripts/autotweak';
if (!is_executable($script)) {
    http_response_code(500);
    header('Content-Type: text/plain; charset=UTF-8');
    echo "autotweak diagnostics script not found\n";
    exit(1);
}

$stamp = gmdate('Ymd\THis\Z');
header('Content-Type: text/plain; charset=UTF-8');
header('Content-Disposition: attachment; filename="autotweak-diagnostics-'.$stamp.'.txt"');
header('X-Content-Type-Options: nosniff');
header('Cache-Control: no-store');

passthru(escapeshellarg($script).' dump_diagnostics', $rc);
if ($rc !== 0) {
    echo "\n(diagnostics exited with status $rc)\n";
}
?>
