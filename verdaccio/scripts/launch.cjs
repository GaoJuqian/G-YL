'use strict';

const fs = require('node:fs');
const { spawn } = require('node:child_process');

const [nodePath, cliPath, configPath, listen, publicUrl, workingDirectory, stdoutPath, stderrPath] = process.argv.slice(2);
if ([nodePath, cliPath, configPath, listen, publicUrl, workingDirectory, stdoutPath, stderrPath].some((value) => !value)) {
  console.error('Invalid Verdaccio launcher arguments.');
  process.exit(2);
}

const stdout = fs.openSync(stdoutPath, 'a');
const stderr = fs.openSync(stderrPath, 'a');
const child = spawn(nodePath, [cliPath, '--config', configPath, '--listen', listen], {
  cwd: workingDirectory,
  detached: true,
  env: { ...process.env, VERDACCIO_PUBLIC_URL: publicUrl },
  stdio: ['ignore', stdout, stderr],
  windowsHide: true,
});

child.once('error', (error) => {
  console.error(error.message);
  process.exitCode = 1;
});

child.once('spawn', () => {
  process.stdout.write(`${child.pid}\n`);
  child.unref();
});
