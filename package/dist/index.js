var __defProp = Object.defineProperty;
var __getOwnPropNames = Object.getOwnPropertyNames;
var __esm = (fn, res) => function __init() {
  return fn && (res = (0, fn[__getOwnPropNames(fn)[0]])(fn = 0)), res;
};
var __export = (target, all) => {
  for (var name in all)
    __defProp(target, name, { get: all[name], enumerable: true });
};

// src/types.ts
var Status, Existence;
var init_types = __esm({
  "src/types.ts"() {
    "use strict";
    Status = {
      SUCCESS: "success",
      ERROR: "error",
      SKIPPED: "skipped"
    };
    Existence = {
      EXISTS: "exists",
      NOT_EXISTS: "not_exists",
      UNCERTAIN: "uncertain"
    };
  }
});

// src/constants.ts
var TIMEOUTS, CONCURRENCY, CACHE, RETRY, SIZES, DEFAULTS, PRERELEASE_PATTERNS, BLOCKED_REGISTRIES, VERSION_TAG_PREFIX, DEFAULT_CONFIG;
var init_constants = __esm({
  "src/constants.ts"() {
    "use strict";
    TIMEOUTS = {
      BASE: 12e4,
      // 2 minutes - base timeout for publishing
      MAX: 6e5,
      // 10 minutes - maximum timeout cap
      PER_MB: 3e4,
      // 30 seconds per MB for large files
      HTTP_REQUEST: 1e4,
      // 10 seconds for HTTP requests
      HTTP_REQUEST_RETRY: 15e3,
      // 15 seconds for retry attempts
      NPM_CONFIG: 2e3,
      // 2 seconds for npm config commands
      DOWNLOAD: 3e4,
      // 30 seconds for package downloads
      PACKAGE_INFO: 2e3
      // 2 seconds for extracting package info
    };
    CONCURRENCY = {
      PUBLISH: 5,
      PUBLISH_LOW: 3,
      PRE_CHECK: 10,
      FETCH: 5,
      VERIFY: 10,
      PACKAGE_INFO: 15
    };
    CACHE = {
      MAX_SIZE: 1e4,
      EVICTION_COUNT: 1e3
    };
    RETRY = {
      MAX_ATTEMPTS: 3,
      PRE_CHECK_ATTEMPTS: 2,
      INITIAL_BACKOFF: 1e3,
      MAX_BACKOFF: 1e4,
      BACKOFF_MULTIPLIER: 2,
      JITTER_MAX: 500
    };
    SIZES = {
      KB: 1024,
      MB: 1024 * 1024,
      BUFFER_1MB: 1024 * 1024,
      BUFFER_10MB: 10 * 1024 * 1024
    };
    DEFAULTS = {
      REGISTRY_URL: "http://localhost:4873",
      NPM_REGISTRY_URL: "https://registry.npmjs.org",
      LOCKFILE_PATH: "./pnpm-lock.yaml",
      PACKAGES_DIR: "./airgap-packages"
    };
    PRERELEASE_PATTERNS = [
      { pattern: "-beta", tag: "beta" },
      { pattern: "-alpha", tag: "alpha" },
      { pattern: "-rc", tag: "rc" },
      { pattern: "-next", tag: "next" },
      { pattern: "-canary", tag: "canary" },
      { pattern: "-dev", tag: "dev" },
      { pattern: "-pre", tag: "pre" },
      { pattern: "-nightly", tag: "nightly" },
      { pattern: "-snapshot", tag: "snapshot" },
      { pattern: "-experimental", tag: "experimental" }
    ];
    BLOCKED_REGISTRIES = [
      "registry.npmjs.org",
      "registry.yarnpkg.com",
      "registry.npmmirror.com",
      "npm.pkg.github.com"
    ];
    VERSION_TAG_PREFIX = "legacy";
    DEFAULT_CONFIG = {
      fetch: {
        lockfilePath: "./pnpm-lock.yaml",
        outputDir: "./airgap-packages",
        concurrency: 5,
        registryUrl: "https://registry.npmjs.org",
        registryStatePath: null,
        skipOptional: false,
        debug: false
      },
      publish: {
        packagesDir: "./airgap-packages",
        registryUrl: "http://localhost:4873",
        concurrency: 3,
        skipExisting: true,
        dryRun: false,
        debug: false
      },
      sync: {
        sourceRegistry: "",
        destRegistry: "http://localhost:4873",
        outputDir: "./sync-packages",
        scope: null,
        packageList: null,
        maxVersions: null,
        sinceDate: null,
        concurrency: 5,
        skipExisting: true,
        downloadOnly: false,
        publishOnly: false,
        dryRun: false,
        debug: false
      },
      registryState: {
        registryUrl: "http://localhost:4873",
        outputPath: "./registry-state.json",
        scope: null,
        concurrency: 10,
        debug: false
      }
    };
  }
});

// src/utils/logger.ts
import chalk from "chalk";
function setDebugMode(enabled) {
  debugMode = enabled;
}
function getTimestamp() {
  return (/* @__PURE__ */ new Date()).toISOString().split("T")[1].slice(0, -1);
}
function debug(message, data) {
  if (!debugMode) return;
  const timestamp = getTimestamp();
  if (data !== void 0) {
    console.log(chalk.gray(`[${timestamp}] [DEBUG] ${message}`), data);
  } else {
    console.log(chalk.gray(`[${timestamp}] [DEBUG] ${message}`));
  }
}
var debugMode;
var init_logger = __esm({
  "src/utils/logger.ts"() {
    "use strict";
    debugMode = false;
  }
});

// src/utils/validation.ts
import fs from "fs-extra";
function isValidUrl(urlString) {
  try {
    const url = new URL(urlString);
    return url.protocol === "http:" || url.protocol === "https:";
  } catch {
    return false;
  }
}
function validateRegistryUrl(registryUrl) {
  if (!registryUrl) {
    throw new Error("Registry URL is required");
  }
  if (!isValidUrl(registryUrl)) {
    throw new Error(
      `Invalid registry URL: "${registryUrl}"
URL must start with http:// or https://
Example: http://localhost:4873 or https://registry.npmjs.org`
    );
  }
}
async function validateDirectory(dirPath, description = "Directory") {
  try {
    const stats = await fs.stat(dirPath);
    if (!stats.isDirectory()) {
      throw new Error(`${description} path exists but is not a directory: ${dirPath}`);
    }
  } catch (error) {
    if (error.code === "ENOENT") {
      throw new Error(`${description} not found: ${dirPath}`);
    }
    throw error;
  }
}
async function validateFile(filePath, description = "File") {
  try {
    const stats = await fs.stat(filePath);
    if (!stats.isFile()) {
      throw new Error(`${description} path exists but is not a file: ${filePath}`);
    }
  } catch (error) {
    if (error.code === "ENOENT") {
      throw new Error(`${description} not found: ${filePath}`);
    }
    throw error;
  }
}
function isValidVersion(version) {
  if (!version || typeof version !== "string") {
    return false;
  }
  const semverPattern = /^\d+\.\d+\.\d+(-[a-zA-Z0-9.-]+)?(\+[a-zA-Z0-9.-]+)?$/;
  return semverPattern.test(version);
}
var init_validation = __esm({
  "src/utils/validation.ts"() {
    "use strict";
  }
});

// src/core/lockfile.ts
import fs2 from "fs-extra";
import yaml from "js-yaml";
function parsePackageKey(key) {
  if (!key || typeof key !== "string") {
    return null;
  }
  let cleanKey = key.replace(/^\//, "");
  const skipPatterns = [
    "file:",
    "link:",
    "git+",
    "git:",
    "github:",
    "bitbucket:",
    "gitlab:",
    ".git",
    "workspace:"
  ];
  if (skipPatterns.some((p) => cleanKey.includes(p))) {
    debug(`Skipping non-registry package: ${key}`);
    return null;
  }
  const aliasMatch = cleanKey.match(/^(?:@[^/]+\/)?[^@]+@npm:(.+)$/);
  if (aliasMatch) {
    cleanKey = aliasMatch[1];
    debug(`Resolved alias to: ${cleanKey}`);
  }
  cleanKey = cleanKey.replace(/_[a-zA-Z0-9]+=$/, "");
  const peerDepIndex = cleanKey.indexOf("(");
  if (peerDepIndex > 0) {
    cleanKey = cleanKey.substring(0, peerDepIndex);
  }
  const scopedMatch = cleanKey.match(/^(@[^@/]+\/[^@/]+)[@/](.+)$/);
  if (scopedMatch) {
    const [, name, version] = scopedMatch;
    if (isValidVersion(version)) {
      return { name, version };
    }
  }
  const regularMatch = cleanKey.match(/^([^@/]+)[@/](.+)$/);
  if (regularMatch) {
    const [, name, version] = regularMatch;
    if (isValidVersion(version) && !name.startsWith("@")) {
      return { name, version };
    }
  }
  debug(`Could not parse package key: ${key}`);
  return null;
}
function constructTarballUrl(name, version, registry = DEFAULTS.NPM_REGISTRY_URL) {
  registry = registry.replace(/\/$/, "");
  if (name.startsWith("@")) {
    const encoded = name.replace("/", "%2f");
    const packagePart = name.split("/")[1];
    return `${registry}/${encoded}/-/${packagePart}-${version}.tgz`;
  }
  return `${registry}/${name}/-/${name}-${version}.tgz`;
}
async function parseLockfile(lockfilePath, options = {}) {
  const { registryUrl = DEFAULTS.NPM_REGISTRY_URL, skipOptional = false } = options;
  const content = await fs2.readFile(lockfilePath, "utf8");
  const lockfile = yaml.load(content);
  const packages = /* @__PURE__ */ new Map();
  const skipped = { nonRegistry: 0, invalid: 0, duplicate: 0, optional: 0 };
  const lockfileVersion = String(lockfile.lockfileVersion || "6.0");
  const majorVersion = parseInt(lockfileVersion.split(".")[0], 10);
  debug(`Parsing lockfile version ${lockfileVersion} (major: ${majorVersion})`);
  if (lockfile.packages) {
    for (const [key, value] of Object.entries(lockfile.packages)) {
      if (skipOptional && value?.optional === true) {
        skipped.optional++;
        continue;
      }
      const packageInfo = parsePackageKey(key);
      if (!packageInfo) {
        skipped.nonRegistry++;
        continue;
      }
      const { name, version } = packageInfo;
      const packageId = `${name}@${version}`;
      if (packages.has(packageId)) {
        skipped.duplicate++;
        continue;
      }
      let tarballUrl;
      let integrity;
      if (value?.resolution?.tarball) {
        tarballUrl = value.resolution.tarball;
        integrity = value.resolution.integrity;
      } else if (value?.resolution?.integrity) {
        tarballUrl = constructTarballUrl(name, version, registryUrl);
        integrity = value.resolution.integrity;
      } else if (value?.integrity) {
        tarballUrl = constructTarballUrl(name, version, registryUrl);
        integrity = value.integrity;
      } else {
        tarballUrl = constructTarballUrl(name, version, registryUrl);
      }
      packages.set(packageId, {
        name,
        version,
        tarballUrl,
        integrity,
        dev: value?.dev === true,
        optional: value?.optional === true
      });
    }
  }
  if (majorVersion >= 9 && lockfile.snapshots) {
    for (const [key, value] of Object.entries(lockfile.snapshots)) {
      const packageInfo = parsePackageKey(key);
      if (!packageInfo) continue;
      const { name, version } = packageInfo;
      const packageId = `${name}@${version}`;
      if (packages.has(packageId)) continue;
      packages.set(packageId, {
        name,
        version,
        tarballUrl: constructTarballUrl(name, version, registryUrl),
        integrity: value?.resolution?.integrity,
        dev: value?.dev === true,
        optional: value?.optional === true,
        fromSnapshots: true
      });
    }
  }
  debug(`Parsed ${packages.size} packages from lockfile`);
  debug(
    `Skipped: ${skipped.nonRegistry} non-registry, ${skipped.invalid} invalid, ${skipped.duplicate} duplicate, ${skipped.optional} optional`
  );
  return { packages, skipped, lockfileVersion };
}
var init_lockfile = __esm({
  "src/core/lockfile.ts"() {
    "use strict";
    init_constants();
    init_logger();
    init_validation();
  }
});

// src/ui/progress.ts
import ora from "ora";
import chalk2 from "chalk";
function formatCounts(state) {
  const parts = [
    chalk2.green(`\u2713 ${state.success}`),
    chalk2.gray(`\u2298 ${state.skipped}`),
    chalk2.red(`\u2717 ${state.failed}`)
  ];
  return `${parts.join(" \u2502 ")} ${chalk2.dim(`(${state.completed}/${state.total})`)}`;
}
function createSpinner(text) {
  return ora(text).start();
}
function printHeader(title, subtitle) {
  console.log();
  console.log(chalk2.bold.blue(`\u{1F4E6} ${title}`));
  if (subtitle) {
    console.log(chalk2.gray(subtitle));
  }
  console.log();
}
function printInfo(label, value) {
  console.log(chalk2.gray(`${label}: `) + chalk2.white(value));
}
function printSummary(stats) {
  console.log();
  console.log(chalk2.bold("Summary"));
  console.log(chalk2.gray("\u2500".repeat(30)));
  for (const [key, value] of Object.entries(stats)) {
    if (value === void 0) continue;
    const label = key.charAt(0).toUpperCase() + key.slice(1);
    let color = chalk2.white;
    if (key === "success" || key === "downloaded" || key === "published") {
      color = chalk2.green;
    } else if (key === "failed" || key === "errors") {
      color = value > 0 ? chalk2.red : chalk2.gray;
    } else if (key === "skipped") {
      color = chalk2.gray;
    }
    console.log(`  ${label}: ${color(value.toString())}`);
  }
}
function printErrors(errors, maxShow = 10) {
  if (errors.length === 0) return;
  console.log();
  console.log(chalk2.red(`Errors (${errors.length}):`));
  errors.slice(0, maxShow).forEach((err) => {
    console.log(chalk2.red(`  \u2022 ${err.package}: ${err.error || "Unknown error"}`));
  });
  if (errors.length > maxShow) {
    console.log(chalk2.gray(`  ... and ${errors.length - maxShow} more`));
  }
}
var ProgressTracker;
var init_progress = __esm({
  "src/ui/progress.ts"() {
    "use strict";
    ProgressTracker = class {
      spinner;
      state;
      label;
      constructor(label, total, initialSkipped = 0) {
        this.label = label;
        this.state = {
          success: 0,
          skipped: initialSkipped,
          failed: 0,
          completed: initialSkipped,
          total
        };
        this.spinner = ora({
          text: this.formatText(),
          prefixText: ""
        }).start();
        if (initialSkipped > 0) {
          this.update();
        }
      }
      formatText() {
        return `${this.label} ${formatCounts(this.state)}`;
      }
      update(delta) {
        if (delta) {
          if (delta.success) {
            this.state.success += delta.success;
            this.state.completed += delta.success;
          }
          if (delta.skipped) {
            this.state.skipped += delta.skipped;
            this.state.completed += delta.skipped;
          }
          if (delta.failed) {
            this.state.failed += delta.failed;
            this.state.completed += delta.failed;
          }
        }
        this.spinner.text = this.formatText();
      }
      success() {
        this.update({ success: 1 });
      }
      skip() {
        this.update({ skipped: 1 });
      }
      fail() {
        this.update({ failed: 1 });
      }
      // For pre-checked items that don't need individual updates
      markPreChecked(count) {
        this.state.completed = count;
        this.state.skipped = count;
        this.update();
      }
      complete(message) {
        this.spinner.succeed(message || this.formatText());
      }
      error(message) {
        this.spinner.fail(message);
      }
      warn(message) {
        this.spinner.warn(message);
      }
      get stats() {
        return { ...this.state };
      }
    };
  }
});

// src/utils/cache.ts
var LRUCache;
var init_cache = __esm({
  "src/utils/cache.ts"() {
    "use strict";
    init_logger();
    LRUCache = class {
      maxSize;
      evictionCount;
      cache;
      accessOrder;
      constructor(maxSize, evictionCount = 100) {
        this.maxSize = maxSize;
        this.evictionCount = evictionCount;
        this.cache = /* @__PURE__ */ new Map();
        this.accessOrder = [];
      }
      get(key) {
        if (this.cache.has(key)) {
          this.updateAccessOrder(key);
          return this.cache.get(key);
        }
        return void 0;
      }
      has(key) {
        return this.cache.has(key);
      }
      set(key, value) {
        if (!this.cache.has(key) && this.cache.size >= this.maxSize) {
          this.evict();
        }
        this.cache.set(key, value);
        this.updateAccessOrder(key);
      }
      delete(key) {
        const index = this.accessOrder.indexOf(key);
        if (index > -1) {
          this.accessOrder.splice(index, 1);
        }
        return this.cache.delete(key);
      }
      clear() {
        this.cache.clear();
        this.accessOrder = [];
      }
      get size() {
        return this.cache.size;
      }
      entries() {
        return this.cache.entries();
      }
      updateAccessOrder(key) {
        const index = this.accessOrder.indexOf(key);
        if (index > -1) {
          this.accessOrder.splice(index, 1);
        }
        this.accessOrder.push(key);
      }
      evict() {
        const toRemove = this.accessOrder.splice(0, this.evictionCount);
        for (const key of toRemove) {
          this.cache.delete(key);
        }
        debug(`LRU Cache evicted ${toRemove.length} entries, size now: ${this.cache.size}`);
      }
    };
  }
});

// src/utils/http.ts
import http from "http";
import https from "https";
import { exec as exec2 } from "child_process";
import { promisify as promisify2 } from "util";
import fs5 from "fs";
import fsPromises from "fs/promises";
function httpRequest(url, options = {}, maxRedirects = 5) {
  return new Promise((resolve, reject) => {
    const parsedUrl = new URL(url);
    const httpModule = parsedUrl.protocol === "https:" ? https : http;
    const requestOptions = {
      timeout: options.timeout || TIMEOUTS.HTTP_REQUEST,
      headers: options.headers || {}
    };
    debug(`HTTP GET ${url}`);
    const req = httpModule.get(url, requestOptions, (res) => {
      if ((res.statusCode === 301 || res.statusCode === 302 || res.statusCode === 307 || res.statusCode === 308) && res.headers.location) {
        if (maxRedirects <= 0) {
          reject(new Error("Too many redirects"));
          return;
        }
        const redirectUrl = new URL(res.headers.location, url).toString();
        debug(`Following redirect to ${redirectUrl}`);
        httpRequest(redirectUrl, options, maxRedirects - 1).then(resolve).catch(reject);
        return;
      }
      let data = "";
      res.on("data", (chunk) => {
        data += chunk;
      });
      res.on("end", () => {
        resolve({
          statusCode: res.statusCode || 0,
          data,
          headers: res.headers
        });
      });
    });
    req.on("error", (error) => {
      debug(`HTTP request error: ${error.message}`);
      reject(error);
    });
    req.on("timeout", () => {
      req.destroy();
      reject(new Error("Request timed out"));
    });
  });
}
async function getAuthToken(registryUrl) {
  if (authTokenCache.has(registryUrl)) {
    return authTokenCache.get(registryUrl) || null;
  }
  try {
    const url = new URL(registryUrl);
    const registryHost = `//${url.host}${url.pathname}`.replace(/\/$/, "");
    const registryKey = `${registryHost}/:_authToken`;
    const { stdout: userConfigPath } = await execAsync2("npm config get userconfig", {
      timeout: TIMEOUTS.NPM_CONFIG
    });
    const npmrcPath = userConfigPath.trim();
    if (fs5.existsSync(npmrcPath)) {
      const npmrcContent = await fsPromises.readFile(npmrcPath, "utf8");
      const lines = npmrcContent.split("\n");
      for (const line of lines) {
        if (line.startsWith(registryKey)) {
          const token = line.split("=")[1]?.trim();
          if (token) {
            authTokenCache.set(registryUrl, token);
            debug(`Found auth token for ${registryUrl}`);
            return token;
          }
        }
      }
    }
    debug(`No auth token found for ${registryUrl}`);
    authTokenCache.set(registryUrl, null);
    return null;
  } catch (error) {
    debug(`Error getting auth token: ${error.message}`);
    authTokenCache.set(registryUrl, null);
    return null;
  }
}
async function verifyAuth(registryUrl) {
  try {
    const { stdout } = await execAsync2(`npm whoami --registry "${registryUrl}"`, {
      timeout: TIMEOUTS.HTTP_REQUEST
    });
    return stdout.trim();
  } catch {
    throw new Error(
      `Not authenticated to registry ${registryUrl}.
Please run: npm login --registry ${registryUrl}`
    );
  }
}
function calculateBackoffDelay(attempt, initialDelay = RETRY.INITIAL_BACKOFF, maxDelay = RETRY.MAX_BACKOFF, multiplier = RETRY.BACKOFF_MULTIPLIER) {
  const baseDelay = Math.min(initialDelay * Math.pow(multiplier, attempt - 1), maxDelay);
  const jitter = Math.floor(Math.random() * RETRY.JITTER_MAX);
  return baseDelay + jitter;
}
function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}
function clearAuthCache() {
  authTokenCache.clear();
}
var execAsync2, authTokenCache;
var init_http = __esm({
  "src/utils/http.ts"() {
    "use strict";
    init_constants();
    init_logger();
    execAsync2 = promisify2(exec2);
    authTokenCache = /* @__PURE__ */ new Map();
  }
});

// src/core/registry.ts
import axios2 from "axios";
async function packageExists(name, version, registryUrl, options = {}) {
  const { useCache = true, maxRetries = RETRY.PRE_CHECK_ATTEMPTS } = options;
  const cacheKey = `${registryUrl}::${name}@${version}`;
  if (useCache && existenceCache.has(cacheKey)) {
    const cached = existenceCache.get(cacheKey);
    debug(`Cache hit for ${name}@${version}: ${cached.status}`);
    return cached;
  }
  const encodedName = name.startsWith("@") ? `@${encodeURIComponent(name.slice(1))}` : encodeURIComponent(name);
  const packageUrl = `${registryUrl.replace(/\/$/, "")}/${encodedName}`;
  const authToken = await getAuthToken(registryUrl);
  const headers = {};
  if (authToken) {
    headers["Authorization"] = `Bearer ${authToken}`;
  }
  let lastError = null;
  for (let attempt = 1; attempt <= maxRetries; attempt++) {
    try {
      const timeout = attempt === 1 ? TIMEOUTS.HTTP_REQUEST : TIMEOUTS.HTTP_REQUEST_RETRY;
      const response = await httpRequest(packageUrl, { headers, timeout });
      if (response.statusCode === 200) {
        try {
          const packageData = JSON.parse(response.data);
          const versionExists = packageData.versions && packageData.versions[version] !== void 0;
          const result = {
            status: versionExists ? Existence.EXISTS : Existence.NOT_EXISTS,
            certain: true
          };
          existenceCache.set(cacheKey, result);
          debug(`Package ${name}@${version} ${versionExists ? "exists" : "does not exist"} (certain)`);
          return result;
        } catch (parseError) {
          debug(`JSON parse error for ${name}: ${parseError.message}`);
          lastError = `Failed to parse registry response: ${parseError.message}`;
          break;
        }
      } else if (response.statusCode === 404) {
        const result = {
          status: Existence.NOT_EXISTS,
          certain: true
        };
        existenceCache.set(cacheKey, result);
        debug(`Package ${name}@${version} not found (404)`);
        return result;
      } else if (response.statusCode === 401 || response.statusCode === 403) {
        debug(`Auth error for ${name}: ${response.statusCode}`);
        return {
          status: Existence.UNCERTAIN,
          certain: false,
          error: `Authentication error (${response.statusCode})`
        };
      } else {
        lastError = `HTTP ${response.statusCode}`;
        debug(`HTTP ${response.statusCode} for ${name}@${version}, attempt ${attempt}/${maxRetries}`);
      }
    } catch (error) {
      lastError = error.message;
      debug(`Request error for ${name}@${version}: ${lastError}, attempt ${attempt}/${maxRetries}`);
    }
    if (attempt < maxRetries) {
      const delay = calculateBackoffDelay(attempt);
      debug(`Retrying in ${delay}ms...`);
      await sleep(delay);
    }
  }
  debug(`Package ${name}@${version} check uncertain after ${maxRetries} attempts: ${lastError}`);
  return {
    status: Existence.UNCERTAIN,
    certain: false,
    error: lastError || "Unknown error"
  };
}
function isPublicRegistry(registryUrl) {
  try {
    const url = new URL(registryUrl);
    return BLOCKED_REGISTRIES.some(
      (blocked) => url.hostname === blocked || url.hostname.endsWith("." + blocked)
    );
  } catch {
    return false;
  }
}
async function getPackageMetadata(packageName, registryUrl, options = {}) {
  const { authToken = null } = options;
  const encodedName = packageName.startsWith("@") ? `@${encodeURIComponent(packageName.slice(1))}` : encodeURIComponent(packageName);
  const url = `${registryUrl.replace(/\/$/, "")}/${encodedName}`;
  const headers = {
    Accept: "application/json"
  };
  if (authToken) {
    headers["Authorization"] = `Bearer ${authToken}`;
  }
  try {
    const response = await axios2.get(url, {
      headers,
      timeout: TIMEOUTS.HTTP_REQUEST * 2,
      validateStatus: (status) => status === 200
    });
    return response.data;
  } catch (error) {
    debug(`Failed to get metadata for ${packageName}: ${error.message}`);
    return null;
  }
}
async function listAllPackages(registryUrl, options = {}) {
  const { scope = null, authToken = null } = options;
  const headers = {};
  if (authToken) {
    headers["Authorization"] = `Bearer ${authToken}`;
  }
  const packages = /* @__PURE__ */ new Map();
  const endpoints = [
    "/-/all",
    "/-/v1/search?text=*&size=5000",
    "/_all_docs"
  ];
  for (const endpoint of endpoints) {
    try {
      const url = `${registryUrl.replace(/\/$/, "")}${endpoint}`;
      debug(`Trying endpoint: ${url}`);
      const response = await axios2.get(url, {
        headers,
        timeout: TIMEOUTS.MAX,
        maxContentLength: 500 * 1024 * 1024,
        validateStatus: (status) => status === 200
      });
      const data = response.data;
      if (typeof data === "object" && !Array.isArray(data)) {
        if (data._updated) {
          delete data._updated;
        }
        for (const [name, meta] of Object.entries(data)) {
          if (scope && !name.startsWith(`${scope}/`)) {
            continue;
          }
          const typedMeta = meta;
          packages.set(name, {
            name,
            versions: typedMeta.versions || typedMeta["dist-tags"] || {},
            "dist-tags": typedMeta["dist-tags"],
            time: typedMeta.time
          });
        }
        debug(`Found ${packages.size} packages from /-/all endpoint`);
        return packages;
      }
      if (data.objects && Array.isArray(data.objects)) {
        for (const obj of data.objects) {
          const name = obj.package?.name;
          if (!name) continue;
          if (scope && !name.startsWith(`${scope}/`)) {
            continue;
          }
          packages.set(name, {
            name,
            versions: {},
            "dist-tags": {}
          });
        }
        debug(`Found ${packages.size} packages from search API`);
        return packages;
      }
    } catch (error) {
      debug(`Endpoint ${endpoint} failed: ${error.message}`);
      continue;
    }
  }
  if (packages.size === 0) {
    throw new Error(
      `Could not list packages from registry ${registryUrl}
The registry may not support package listing, or authentication may be required.
You can try:
  1. Providing an auth token
  2. Using a package list file with --package-list
  3. Specifying scopes to sync with --scope`
    );
  }
  return packages;
}
function clearExistenceCache() {
  existenceCache.clear();
}
function getCacheStats() {
  return {
    existenceCache: {
      size: existenceCache.size,
      maxSize: CACHE.MAX_SIZE
    }
  };
}
var existenceCache;
var init_registry = __esm({
  "src/core/registry.ts"() {
    "use strict";
    init_types();
    init_constants();
    init_cache();
    init_http();
    init_logger();
    existenceCache = new LRUCache(CACHE.MAX_SIZE, CACHE.EVICTION_COUNT);
  }
});

// src/commands/registry-state.ts
var registry_state_exports = {};
__export(registry_state_exports, {
  REGISTRY_STATE_VERSION: () => REGISTRY_STATE_VERSION,
  buildVersionLookup: () => buildVersionLookup,
  exportRegistryState: () => exportRegistryState,
  filterMissingPackages: () => filterMissingPackages,
  loadRegistryState: () => loadRegistryState,
  registryStateFromLockfile: () => registryStateFromLockfile,
  validateRegistryState: () => validateRegistryState
});
import fs6 from "fs-extra";
import path2 from "path";
import pLimit from "p-limit";
import chalk3 from "chalk";
function validateRegistryState(state) {
  if (!state || typeof state !== "object") {
    throw new Error("Invalid registry state: expected an object");
  }
  const s = state;
  if (s.version !== REGISTRY_STATE_VERSION) {
    throw new Error(`Unsupported registry state version: ${s.version} (expected ${REGISTRY_STATE_VERSION})`);
  }
  if (!s.packages || typeof s.packages !== "object") {
    throw new Error("Invalid registry state: missing packages object");
  }
  for (const [name, versions] of Object.entries(s.packages)) {
    if (!Array.isArray(versions)) {
      throw new Error(`Invalid registry state: package "${name}" versions should be an array`);
    }
  }
}
async function loadRegistryState(filePath) {
  if (!await fs6.pathExists(filePath)) {
    throw new Error(`Registry state file not found: ${filePath}`);
  }
  const content = await fs6.readFile(filePath, "utf8");
  let state;
  try {
    state = JSON.parse(content);
  } catch (e) {
    throw new Error(`Failed to parse registry state file: ${e.message}`);
  }
  validateRegistryState(state);
  return state;
}
function buildVersionLookup(registryState) {
  const lookup = /* @__PURE__ */ new Map();
  for (const [name, versions] of Object.entries(registryState.packages)) {
    lookup.set(name, new Set(versions));
  }
  return lookup;
}
function filterMissingPackages(lockfilePackages, versionLookup) {
  const missing = /* @__PURE__ */ new Map();
  const existing = /* @__PURE__ */ new Map();
  for (const [packageId, info] of lockfilePackages) {
    const versions = versionLookup.get(info.name);
    if (versions && versions.has(info.version)) {
      existing.set(packageId, info);
    } else {
      missing.set(packageId, info);
    }
  }
  return {
    missing,
    existing,
    stats: {
      total: lockfilePackages.size,
      missing: missing.size,
      existing: existing.size
    }
  };
}
async function exportRegistryState(config = {}) {
  const finalConfig = {
    ...DEFAULT_CONFIG.registryState,
    ...config
  };
  const {
    registryUrl,
    outputPath,
    scope,
    concurrency,
    debug: debugEnabled
  } = finalConfig;
  if (debugEnabled) {
    setDebugMode(true);
  }
  if (!isValidUrl(registryUrl)) {
    throw new Error(`Invalid registry URL: ${registryUrl}`);
  }
  printHeader("Registry State Export");
  printInfo("Registry", registryUrl);
  printInfo("Output", outputPath);
  if (scope) {
    printInfo("Scope", scope);
  }
  const authToken = await getAuthToken(registryUrl);
  if (authToken) {
    debug("Found auth token for registry");
  }
  const listSpinner = createSpinner("Fetching package list...");
  let packageList;
  try {
    packageList = await listAllPackages(registryUrl, { scope, authToken });
    listSpinner.succeed(`Found ${packageList.size} packages`);
  } catch (error) {
    listSpinner.fail("Failed to list packages");
    throw error;
  }
  if (packageList.size === 0) {
    console.log(chalk3.yellow("No packages found"));
    const emptyState = {
      version: REGISTRY_STATE_VERSION,
      exportedAt: (/* @__PURE__ */ new Date()).toISOString(),
      registry: registryUrl,
      stats: { totalPackages: 0, totalVersions: 0 },
      packages: {}
    };
    await fs6.writeJson(outputPath, emptyState, { spaces: 2 });
    return { success: true, stats: emptyState.stats };
  }
  const metaSpinner = createSpinner("Fetching version metadata...");
  const packages = {};
  let totalVersions = 0;
  let processed = 0;
  const errors = [];
  const limit = pLimit(concurrency);
  const packageNames = Array.from(packageList.keys());
  await Promise.all(
    packageNames.map(
      (name) => limit(async () => {
        try {
          const metadata = await getPackageMetadata(name, registryUrl, { authToken });
          if (metadata?.versions) {
            const versions = Object.keys(metadata.versions);
            packages[name] = versions;
            totalVersions += versions.length;
            debug(`${name}: ${versions.length} versions`);
          } else {
            packages[name] = [];
          }
        } catch (error) {
          debug(`Error fetching metadata for ${name}: ${error.message}`);
          errors.push({ package: name, error: error.message });
          packages[name] = [];
        }
        processed++;
        metaSpinner.text = `Fetching version metadata... (${processed}/${packageNames.length}) - ${totalVersions} versions`;
      })
    )
  );
  if (errors.length > 0) {
    metaSpinner.warn(`Fetched with ${errors.length} errors - ${totalVersions} versions`);
  } else {
    metaSpinner.succeed(`Fetched ${totalVersions} versions from ${packageNames.length} packages`);
  }
  const registryState = {
    version: REGISTRY_STATE_VERSION,
    exportedAt: (/* @__PURE__ */ new Date()).toISOString(),
    registry: registryUrl,
    stats: {
      totalPackages: Object.keys(packages).length,
      totalVersions
    },
    packages
  };
  await fs6.ensureDir(path2.dirname(outputPath));
  await fs6.writeJson(outputPath, registryState, { spaces: 2 });
  console.log(chalk3.green(`
\u2713 Registry state exported to: ${outputPath}`));
  console.log(chalk3.gray(`  ${registryState.stats.totalPackages} packages, ${registryState.stats.totalVersions} versions`));
  return {
    success: errors.length === 0,
    stats: registryState.stats,
    errors: errors.length > 0 ? errors : void 0
  };
}
async function registryStateFromLockfile(config = {}) {
  const {
    lockfilePath = "pnpm-lock.yaml",
    outputPath = "registry-state.json",
    mergeWith,
    registry = "from-lockfile",
    skipOptional = false,
    debug: debugEnabled = false
  } = config;
  if (debugEnabled) {
    setDebugMode(true);
  }
  printHeader("Registry State from Lockfile");
  printInfo("Lockfile", lockfilePath);
  printInfo("Output", outputPath);
  if (mergeWith) {
    printInfo("Merge with", mergeWith);
  }
  const spinner = createSpinner("Parsing lockfile...");
  await validateFile(lockfilePath);
  const lockfileResult = await parseLockfile(lockfilePath, { skipOptional });
  spinner.succeed(`Parsed ${lockfileResult.packages.size} packages from lockfile (v${lockfileResult.lockfileVersion})`);
  const packages = {};
  for (const [, pkg] of lockfileResult.packages) {
    if (!packages[pkg.name]) {
      packages[pkg.name] = [];
    }
    if (!packages[pkg.name].includes(pkg.version)) {
      packages[pkg.name].push(pkg.version);
    }
  }
  let merged = false;
  if (mergeWith && await fs6.pathExists(mergeWith)) {
    const mergeSpinner = createSpinner("Merging with existing registry state...");
    try {
      const existingState = await loadRegistryState(mergeWith);
      for (const [name, versions] of Object.entries(existingState.packages)) {
        if (!packages[name]) {
          packages[name] = [...versions];
        } else {
          for (const version of versions) {
            if (!packages[name].includes(version)) {
              packages[name].push(version);
            }
          }
        }
      }
      merged = true;
      mergeSpinner.succeed("Merged with existing registry state");
    } catch (error) {
      mergeSpinner.warn(`Could not merge: ${error.message}`);
    }
  }
  for (const name of Object.keys(packages)) {
    packages[name].sort();
  }
  const totalPackages = Object.keys(packages).length;
  const totalVersions = Object.values(packages).reduce((sum, v) => sum + v.length, 0);
  const registryState = {
    version: REGISTRY_STATE_VERSION,
    exportedAt: (/* @__PURE__ */ new Date()).toISOString(),
    registry,
    stats: { totalPackages, totalVersions },
    packages
  };
  await fs6.ensureDir(path2.dirname(outputPath));
  await fs6.writeJson(outputPath, registryState, { spaces: 2 });
  console.log(chalk3.green(`
\u2713 Registry state created from lockfile: ${outputPath}`));
  console.log(chalk3.gray(`  ${totalPackages} packages, ${totalVersions} versions${merged ? " (merged)" : ""}`));
  return {
    success: true,
    stats: { totalPackages, totalVersions },
    merged
  };
}
var REGISTRY_STATE_VERSION;
var init_registry_state = __esm({
  "src/commands/registry-state.ts"() {
    "use strict";
    init_constants();
    init_registry();
    init_lockfile();
    init_http();
    init_logger();
    init_validation();
    init_progress();
    REGISTRY_STATE_VERSION = 1;
  }
});

// src/commands/fetch.ts
init_types();
init_constants();
init_lockfile();
import fs7 from "fs-extra";
import path3 from "path";
import pLimit2 from "p-limit";
import chalk4 from "chalk";

// src/core/tarball.ts
init_types();
init_constants();
init_logger();
import fs4 from "fs-extra";
import path from "path";
import axios from "axios";
import * as tar from "tar";
import { exec } from "child_process";
import { promisify } from "util";

// src/utils/files.ts
init_constants();
import fs3 from "fs-extra";
async function getFileSizeString(filePath) {
  try {
    const stats = await fs3.stat(filePath);
    const bytes = stats.size;
    const sizes = ["B", "KB", "MB", "GB"];
    if (bytes === 0) return "0 B";
    const i = Math.floor(Math.log(bytes) / Math.log(SIZES.KB));
    return `${(bytes / Math.pow(SIZES.KB, i)).toFixed(1)} ${sizes[i]}`;
  } catch {
    return "unknown size";
  }
}
async function calculateTimeout(filePath) {
  try {
    const stats = await fs3.stat(filePath);
    const fileSizeMB = stats.size / SIZES.MB;
    const timeout = TIMEOUTS.BASE + Math.floor(fileSizeMB * TIMEOUTS.PER_MB);
    return Math.min(timeout, TIMEOUTS.MAX);
  } catch {
    return TIMEOUTS.BASE;
  }
}
function generateFilename(name, version) {
  return `${name.replace("/", "-").replace("@", "")}-${version}.tgz`;
}

// src/core/tarball.ts
var execAsync = promisify(exec);
async function getPackageInfo(tarballPath) {
  const results = {
    main: null,
    fallback: null
  };
  await tar.t({
    file: tarballPath,
    onentry: (entry) => {
      if (entry.path === "package/package.json" || entry.path === "package.json" || entry.path.endsWith("/package.json")) {
        const chunks = [];
        let chunkSize = 0;
        entry.on("data", (chunk) => {
          chunkSize += chunk.length;
          if (chunkSize > SIZES.BUFFER_1MB) {
            entry.destroy();
            return;
          }
          chunks.push(chunk);
        });
        entry.on("end", () => {
          try {
            if (chunkSize > SIZES.BUFFER_1MB) {
              debug(`Package.json too large in ${path.basename(tarballPath)}`);
              return;
            }
            const parsed = JSON.parse(Buffer.concat(chunks).toString());
            if (entry.path === "package/package.json" || entry.path === "package.json") {
              results.main = parsed;
            } else if (!results.main) {
              results.fallback = parsed;
            }
          } catch (parseError) {
            debug(`Failed to parse package.json from ${path.basename(tarballPath)}: ${parseError.message}`);
          }
        });
      }
    }
  });
  const packageJson = results.main ?? results.fallback;
  if (!packageJson || !packageJson.name || !packageJson.version) {
    throw new Error("Invalid package.json - missing name or version");
  }
  return packageJson;
}
async function getPackageInfoSimple(tarballPath) {
  const commands = [
    `tar -xzf "${tarballPath}" -O package/package.json`,
    `tar -xzf "${tarballPath}" -O "*/package.json"`,
    `tar -xzf "${tarballPath}" -O package.json`
  ];
  for (const command of commands) {
    try {
      const { stdout } = await execAsync(command, {
        timeout: TIMEOUTS.PACKAGE_INFO,
        maxBuffer: SIZES.BUFFER_1MB
      });
      if (stdout.trim()) {
        const packageJson = JSON.parse(stdout);
        if (packageJson.name && packageJson.version) {
          return packageJson;
        }
      }
    } catch {
      continue;
    }
  }
  throw new Error(`Could not extract package.json from ${path.basename(tarballPath)}`);
}
async function downloadTarball(tarballUrl, outputPath, options = {}) {
  const { authToken = null } = options;
  const packageId = path.basename(outputPath, ".tgz");
  if (await fs4.pathExists(outputPath)) {
    return {
      status: Status.SKIPPED,
      package: packageId,
      reason: "Already downloaded",
      path: outputPath
    };
  }
  try {
    const headers = {};
    if (authToken) {
      headers["Authorization"] = `Bearer ${authToken}`;
    }
    const response = await axios({
      method: "GET",
      url: tarballUrl,
      headers,
      responseType: "stream",
      timeout: TIMEOUTS.DOWNLOAD * 2,
      validateStatus: (status) => status === 200
    });
    await fs4.ensureDir(path.dirname(outputPath));
    const writer = fs4.createWriteStream(outputPath);
    response.data.pipe(writer);
    return new Promise((resolve, reject) => {
      writer.on("finish", () => {
        resolve({
          status: Status.SUCCESS,
          package: packageId,
          path: outputPath,
          size: writer.bytesWritten
        });
      });
      writer.on("error", async (error) => {
        await fs4.unlink(outputPath).catch(() => {
        });
        reject(error);
      });
    });
  } catch (error) {
    await fs4.unlink(outputPath).catch(() => {
    });
    return {
      status: Status.ERROR,
      package: packageId,
      error: error.response ? `HTTP ${error.response.status}` : error.message
    };
  }
}
async function downloadPackage(name, version, tarballUrl, outputDir, options = {}) {
  const filename = generateFilename(name, version);
  const outputPath = path.join(outputDir, filename);
  const result = await downloadTarball(tarballUrl, outputPath, options);
  return {
    ...result,
    name,
    version
  };
}

// src/commands/fetch.ts
init_logger();
init_validation();
init_progress();
async function fetchDependencies(config = {}) {
  const finalConfig = {
    ...DEFAULT_CONFIG.fetch,
    ...config
  };
  const {
    lockfilePath,
    outputDir,
    concurrency,
    registryUrl,
    registryStatePath,
    skipOptional,
    debug: debugEnabled
  } = finalConfig;
  if (debugEnabled) {
    setDebugMode(true);
  }
  await validateFile(lockfilePath, "Lockfile");
  validateRegistryUrl(registryUrl);
  await fs7.ensureDir(outputDir);
  printHeader("Fetch Dependencies");
  printInfo("Lockfile", lockfilePath);
  printInfo("Output", outputDir);
  printInfo("Registry", registryUrl);
  if (skipOptional) {
    printInfo("Options", "Skipping optional dependencies");
  }
  const parseSpinner = createSpinner("Parsing lockfile...");
  const { packages } = await parseLockfile(lockfilePath, { registryUrl, skipOptional });
  parseSpinner.succeed(`Found ${chalk4.bold(packages.size)} packages in lockfile`);
  let packagesToFetch = packages;
  let preExistingInRegistry = 0;
  if (registryStatePath) {
    const stateSpinner = createSpinner("Loading registry state...");
    try {
      const { loadRegistryState: loadRegistryState2, buildVersionLookup: buildVersionLookup2, filterMissingPackages: filterMissingPackages2 } = await Promise.resolve().then(() => (init_registry_state(), registry_state_exports));
      const registryState = await loadRegistryState2(registryStatePath);
      const versionLookup = buildVersionLookup2(registryState);
      const { missing, stats } = filterMissingPackages2(packages, versionLookup);
      packagesToFetch = missing;
      preExistingInRegistry = stats.existing;
      stateSpinner.succeed(`Registry state: ${stats.existing} exist, ${stats.missing} to fetch`);
    } catch (error) {
      stateSpinner.fail(`Failed to load registry state: ${error.message}`);
      throw error;
    }
  }
  if (packagesToFetch.size === 0) {
    console.log(chalk4.green("\n\u2713 All packages already exist!"));
    return {
      success: true,
      total: packages.size,
      downloaded: 0,
      skipped: preExistingInRegistry,
      failed: 0,
      errors: []
    };
  }
  const checkSpinner = createSpinner("Checking existing files...");
  let preExistingFiles = 0;
  const packagesArray = Array.from(packagesToFetch.values());
  for (const pkg of packagesArray) {
    const filename = generateFilename(pkg.name, pkg.version);
    const filePath = path3.join(outputDir, filename);
    if (await fs7.pathExists(filePath)) {
      preExistingFiles++;
    }
  }
  if (preExistingFiles > 0) {
    checkSpinner.succeed(`Found ${preExistingFiles} packages already downloaded`);
  } else {
    checkSpinner.succeed("No existing packages found");
  }
  const metadata = {
    timestamp: (/* @__PURE__ */ new Date()).toISOString(),
    lockfilePath: path3.resolve(lockfilePath),
    registryUrl,
    packageCount: packagesToFetch.size,
    packages: Array.from(packagesToFetch.values()).map((p) => ({
      name: p.name,
      version: p.version,
      dev: p.dev,
      optional: p.optional
    }))
  };
  await fs7.writeJson(path3.join(outputDir, "metadata.json"), metadata, { spaces: 2 });
  const limit = pLimit2(concurrency);
  const progress = new ProgressTracker("Downloading", packagesArray.length, preExistingFiles);
  const errors = [];
  let downloaded = 0;
  let skipped = preExistingFiles;
  const downloadPromises = packagesArray.map(
    (pkg) => limit(async () => {
      const result = await downloadPackage(pkg.name, pkg.version, pkg.tarballUrl, outputDir);
      if (result.status === Status.SUCCESS) {
        downloaded++;
        progress.success();
      } else if (result.status === Status.SKIPPED) {
        if (result.reason !== "Already downloaded") {
          skipped++;
          progress.skip();
        }
      } else {
        errors.push(result);
        progress.fail();
      }
      return result;
    })
  );
  await Promise.all(downloadPromises);
  progress.complete();
  const bundleInfo = {
    created: (/* @__PURE__ */ new Date()).toISOString(),
    lockfilePath: path3.resolve(lockfilePath),
    registryUrl,
    totalPackages: packagesToFetch.size,
    successfulDownloads: downloaded,
    skippedDownloads: skipped,
    failedDownloads: errors.length,
    errors: errors.map((e) => ({
      package: e.package,
      error: e.error
    }))
  };
  await fs7.writeJson(path3.join(outputDir, "bundle-info.json"), bundleInfo, { spaces: 2 });
  printSummary({
    total: packages.size,
    downloaded,
    skipped: preExistingInRegistry + skipped,
    failed: errors.length
  });
  printErrors(errors);
  if (errors.length === 0) {
    console.log(chalk4.green(`
\u2713 All packages downloaded to ${path3.resolve(outputDir)}`));
  }
  return {
    success: errors.length === 0,
    total: packages.size,
    downloaded,
    skipped: preExistingInRegistry + skipped,
    failed: errors.length,
    errors
  };
}

// src/commands/publish.ts
init_types();
init_constants();
init_registry();
import fs8 from "fs-extra";
import path5 from "path";
import pLimit3 from "p-limit";
import chalk5 from "chalk";

// src/core/publisher.ts
init_types();
init_constants();
import { exec as exec3 } from "child_process";
import { promisify as promisify3 } from "util";
import path4 from "path";
init_http();
init_logger();
var execAsync3 = promisify3(exec3);
function detectPrereleaseTag(version) {
  const semverMatch = version.match(/^\d+\.\d+\.\d+-([a-zA-Z]+)/);
  if (semverMatch) {
    const identifier = semverMatch[1].toLowerCase();
    for (const { pattern, tag } of PRERELEASE_PATTERNS) {
      const patternName = pattern.replace("-", "");
      if (identifier === patternName) {
        return tag;
      }
    }
    return identifier;
  }
  const numericPrerelease = /^\d+\.\d+\.\d+-\d+$/;
  if (numericPrerelease.test(version)) {
    return "prerelease";
  }
  for (const { pattern, tag } of PRERELEASE_PATTERNS) {
    if (version.includes(pattern)) {
      return tag;
    }
  }
  return null;
}
function generateVersionTag(version) {
  return `${VERSION_TAG_PREFIX}-${version.replace(/\./g, "-")}`;
}
async function publishPackage(tarballPath, registryUrl, options = {}) {
  const { packageInfo = null, maxRetries = RETRY.MAX_ATTEMPTS, dryRun = false } = options;
  let pkgInfo = packageInfo;
  let packageIdentifier = path4.basename(tarballPath, ".tgz");
  try {
    if (!pkgInfo) {
      try {
        pkgInfo = await getPackageInfo(tarballPath);
      } catch (infoError) {
        debug(`Warning: Could not extract package info for ${packageIdentifier}: ${infoError.message}`);
      }
    }
    if (pkgInfo) {
      packageIdentifier = `${pkgInfo.name}@${pkgInfo.version}`;
    }
    const timeout = await calculateTimeout(tarballPath);
    const prereleaseTag = pkgInfo ? detectPrereleaseTag(pkgInfo.version) : null;
    const tagOption = `--tag ${prereleaseTag || "latest"}`;
    if (dryRun) {
      return {
        status: Status.SUCCESS,
        package: packageIdentifier,
        name: pkgInfo?.name,
        version: pkgInfo?.version,
        dryRun: true,
        tag: prereleaseTag || "latest"
      };
    }
    let lastError = null;
    for (let attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        await execAsync3(
          `npm publish "${tarballPath}" --registry ${registryUrl} ${tagOption} --provenance false`,
          { timeout, maxBuffer: SIZES.BUFFER_10MB }
        );
        return {
          status: Status.SUCCESS,
          package: packageIdentifier,
          name: pkgInfo?.name,
          version: pkgInfo?.version,
          attempt,
          size: await getFileSizeString(tarballPath),
          tag: prereleaseTag || "latest"
        };
      } catch (publishError) {
        lastError = publishError;
        const errorMessage = lastError.message || "";
        if (errorMessage.includes("previously published version") && errorMessage.includes("is higher than") && errorMessage.includes("You must specify a tag")) {
          try {
            const versionTag = pkgInfo ? generateVersionTag(pkgInfo.version) : VERSION_TAG_PREFIX;
            await execAsync3(
              `npm publish "${tarballPath}" --registry ${registryUrl} --tag ${versionTag} --provenance false`,
              { timeout, maxBuffer: SIZES.BUFFER_10MB }
            );
            return {
              status: Status.SUCCESS,
              package: packageIdentifier,
              name: pkgInfo?.name,
              version: pkgInfo?.version,
              attempt,
              note: `Published with tag ${versionTag} (older version)`,
              tag: versionTag
            };
          } catch (retryError) {
            return {
              status: Status.ERROR,
              package: packageIdentifier,
              name: pkgInfo?.name,
              version: pkgInfo?.version,
              error: `Version conflict retry failed: ${retryError.message.split("\n")[0]}`
            };
          }
        }
        if (errorMessage.includes("409") || errorMessage.includes("conflict") || errorMessage.includes("cannot publish over")) {
          return {
            status: Status.SKIPPED,
            package: packageIdentifier,
            name: pkgInfo?.name,
            version: pkgInfo?.version,
            reason: "Already exists (conflict)"
          };
        }
        if (errorMessage.includes("429") || errorMessage.toLowerCase().includes("too many requests")) {
          if (attempt < maxRetries) {
            const rateLimitBackoff = 3e4 * attempt;
            debug(`Rate limited for ${packageIdentifier}, waiting ${rateLimitBackoff}ms`);
            await sleep(rateLimitBackoff);
            continue;
          }
        }
        const retryableErrors = [
          "timeout",
          "ETIMEDOUT",
          "ECONNRESET",
          "ENOTFOUND",
          "ECONNREFUSED",
          "socket hang up",
          "network timeout",
          "EAI_AGAIN"
          // DNS lookup timeout
        ];
        const isRetryable = retryableErrors.some(
          (errorType) => errorMessage.toLowerCase().includes(errorType.toLowerCase())
        );
        if (isRetryable && attempt < maxRetries) {
          const backoffTime = calculateBackoffDelay(attempt);
          debug(`Retry ${attempt}/${maxRetries} for ${packageIdentifier} in ${backoffTime}ms`);
          await sleep(backoffTime);
          continue;
        }
        break;
      }
    }
    return {
      status: Status.ERROR,
      package: packageIdentifier,
      name: pkgInfo?.name,
      version: pkgInfo?.version,
      error: lastError?.message?.split("\n")[0] || "Unknown error",
      attempt: maxRetries
    };
  } catch (error) {
    return {
      status: Status.ERROR,
      package: packageIdentifier,
      error: error.message
    };
  }
}

// src/commands/publish.ts
init_http();
init_logger();
init_validation();
init_progress();
function isBlockedRegistry(registryUrl) {
  try {
    const url = new URL(registryUrl);
    return BLOCKED_REGISTRIES.some(
      (blocked) => url.hostname === blocked || url.hostname.endsWith("." + blocked)
    );
  } catch {
    return false;
  }
}
async function publishPackages(config = {}) {
  const finalConfig = {
    ...DEFAULT_CONFIG.publish,
    ...config
  };
  const {
    packagesDir,
    registryUrl,
    concurrency,
    skipExisting,
    dryRun,
    debug: debugEnabled
  } = finalConfig;
  if (debugEnabled) {
    setDebugMode(true);
  }
  validateRegistryUrl(registryUrl);
  await validateDirectory(packagesDir, "Packages directory");
  if (isBlockedRegistry(registryUrl)) {
    throw new Error(
      `BLOCKED: Cannot publish to public registry "${registryUrl}"!
This tool is designed for private/local registries only.
Publishing to public registries like npmjs.org could:
  - Expose internal packages publicly
  - Cause naming conflicts with existing packages
  - Violate npm terms of service

Use a local registry like Verdaccio instead.`
    );
  }
  printHeader("Publish Packages", dryRun ? chalk5.yellow("DRY RUN MODE") : void 0);
  printInfo("Packages", packagesDir);
  printInfo("Registry", registryUrl);
  if (!dryRun) {
    console.log(chalk5.yellow(`
\u26A0 Make sure you are logged in: npm login --registry ${registryUrl}
`));
  }
  const authSpinner = createSpinner("Verifying authentication...");
  try {
    const username = await verifyAuth(registryUrl);
    authSpinner.succeed(`Authenticated as ${chalk5.bold(username)}`);
  } catch (error) {
    if (dryRun) {
      authSpinner.warn("Could not verify authentication (dry run mode)");
    } else {
      authSpinner.fail("Authentication failed");
      throw error;
    }
  }
  const files = await fs8.readdir(packagesDir);
  const tarballs = files.filter((f) => f.endsWith(".tgz")).map((f) => path5.join(packagesDir, f));
  if (tarballs.length === 0) {
    console.log(chalk5.yellow("No package tarballs found"));
    return { success: true, total: 0, published: 0, skipped: 0, failed: 0, errors: [], dryRun };
  }
  console.log(chalk5.gray(`Found ${tarballs.length} packages to process
`));
  const infoSpinner = createSpinner("Extracting package information...");
  const packageInfoCache = /* @__PURE__ */ new Map();
  let infoExtracted = 0;
  let infoErrors = 0;
  const infoLimit = pLimit3(CONCURRENCY.PACKAGE_INFO);
  await Promise.all(
    tarballs.map(
      (tarball) => infoLimit(async () => {
        try {
          const info = await getPackageInfo(tarball);
          const packageId = `${info.name}@${info.version}`;
          packageInfoCache.set(tarball, { info: { name: info.name, version: info.version }, packageId });
          infoExtracted++;
        } catch {
          infoErrors++;
        }
        infoSpinner.text = `Extracting package information... (${infoExtracted + infoErrors}/${tarballs.length})`;
      })
    )
  );
  infoSpinner.succeed(`Extracted info from ${infoExtracted} packages${infoErrors > 0 ? chalk5.yellow(` (${infoErrors} failed)`) : ""}`);
  const preCheckedPackages = /* @__PURE__ */ new Map();
  let preSkippedCount = 0;
  if (skipExisting && !dryRun) {
    const checkSpinner = createSpinner("Pre-checking existing packages...");
    const checkLimit = pLimit3(CONCURRENCY.PRE_CHECK);
    await Promise.all(
      tarballs.map(
        (tarball) => checkLimit(async () => {
          const cached = packageInfoCache.get(tarball);
          if (!cached) return;
          const result = await packageExists(cached.info.name, cached.info.version, registryUrl);
          if (result.status === Existence.EXISTS && result.certain) {
            preCheckedPackages.set(cached.packageId, { exists: true, certain: true });
            preSkippedCount++;
          } else if (result.status === Existence.NOT_EXISTS && result.certain) {
            preCheckedPackages.set(cached.packageId, { exists: false, certain: true });
          } else {
            preCheckedPackages.set(cached.packageId, { exists: false, certain: false });
          }
        })
      )
    );
    const toPublish = tarballs.length - preSkippedCount;
    checkSpinner.succeed(`Pre-check: ${preSkippedCount} exist, ${toPublish} to publish`);
    if (preSkippedCount === tarballs.length) {
      console.log(chalk5.yellow("\nAll packages already exist - nothing to publish"));
      return { success: true, total: tarballs.length, published: 0, skipped: preSkippedCount, failed: 0, errors: [], dryRun };
    }
  }
  const limit = pLimit3(concurrency);
  const progress = new ProgressTracker("Publishing", tarballs.length, preSkippedCount);
  const errors = [];
  let published = 0;
  let skipped = preSkippedCount;
  await Promise.all(
    tarballs.map(
      (tarball) => limit(async () => {
        const cached = packageInfoCache.get(tarball);
        const packageId = cached?.packageId || path5.basename(tarball, ".tgz");
        if (skipExisting && cached) {
          const preCheck = preCheckedPackages.get(packageId);
          if (preCheck?.exists && preCheck?.certain) {
            return;
          }
        }
        const result = await publishPackage(tarball, registryUrl, {
          packageInfo: cached?.info,
          dryRun
        });
        if (result.status === Status.SUCCESS) {
          published++;
          progress.success();
        } else if (result.status === Status.SKIPPED) {
          skipped++;
          progress.skip();
        } else {
          errors.push(result);
          progress.fail();
        }
      })
    )
  );
  progress.complete();
  let realErrors = errors;
  if (errors.length > 0 && !dryRun) {
    const verifySpinner = createSpinner("Verifying failed packages...");
    const verifyLimit = pLimit3(CONCURRENCY.VERIFY);
    let falseNegatives = 0;
    const verifiedErrors = [];
    await Promise.all(
      errors.map(
        (error) => verifyLimit(async () => {
          if (error.error?.includes("404") && error.name && error.version) {
            const result = await packageExists(error.name, error.version, registryUrl, { useCache: false });
            if (result.status === Existence.EXISTS) {
              falseNegatives++;
              published++;
              return;
            }
          }
          verifiedErrors.push(error);
        })
      )
    );
    realErrors = verifiedErrors;
    if (falseNegatives > 0) {
      verifySpinner.succeed(`Verification: ${falseNegatives} false negatives corrected`);
    } else {
      verifySpinner.succeed("Verification complete");
    }
  }
  const report = {
    timestamp: (/* @__PURE__ */ new Date()).toISOString(),
    registry: registryUrl,
    dryRun,
    total: tarballs.length,
    published,
    skipped,
    failed: realErrors.length,
    errors: realErrors.map((e) => ({
      package: e.package,
      error: e.error
    }))
  };
  await fs8.writeJson(
    path5.join(packagesDir, dryRun ? "dry-run-report.json" : "publish-report.json"),
    report,
    { spaces: 2 }
  );
  printSummary({
    total: tarballs.length,
    [dryRun ? "wouldPublish" : "published"]: published,
    skipped,
    failed: realErrors.length
  });
  printErrors(realErrors);
  const resultMessage = dryRun ? `Dry run complete` : realErrors.length === 0 ? `All packages published successfully!` : `Completed with ${realErrors.length} errors`;
  console.log(realErrors.length === 0 ? chalk5.green(`
\u2713 ${resultMessage}`) : chalk5.yellow(`
\u26A0 ${resultMessage}`));
  return {
    success: realErrors.length === 0,
    total: tarballs.length,
    published,
    skipped,
    failed: realErrors.length,
    errors: realErrors,
    dryRun
  };
}

// src/commands/sync.ts
init_types();
init_constants();
init_registry();
import fs9 from "fs-extra";
import path6 from "path";
import pLimit4 from "p-limit";
import chalk6 from "chalk";
init_http();
init_logger();
init_validation();
init_progress();
async function syncRegistries(config = {}) {
  const finalConfig = {
    ...DEFAULT_CONFIG.sync,
    ...config
  };
  const {
    sourceRegistry,
    destRegistry,
    outputDir,
    scope,
    packageList,
    maxVersions,
    sinceDate,
    concurrency,
    skipExisting,
    downloadOnly,
    publishOnly,
    dryRun,
    debug: debugEnabled
  } = finalConfig;
  if (debugEnabled) {
    setDebugMode(true);
  }
  validateRegistryUrl(sourceRegistry);
  if (!downloadOnly) {
    validateRegistryUrl(destRegistry);
  }
  if (isPublicRegistry(sourceRegistry) && !scope && !packageList) {
    console.log(chalk6.red("\n\u{1F6AB} BLOCKED: Syncing from public npm registry without filters"));
    console.log(chalk6.yellow("\nThe public npm registry contains millions of packages."));
    console.log(chalk6.white("\nUse one of these options:"));
    console.log(chalk6.gray("  --scope @mycompany        Only sync packages in a scope"));
    console.log(chalk6.gray("  --package-list file.txt   Sync packages listed in a file"));
    throw new Error("Full sync from public npm registry is blocked for safety");
  }
  printHeader("Registry Sync", dryRun ? chalk6.yellow("DRY RUN MODE") : void 0);
  printInfo("Source", sourceRegistry);
  if (!downloadOnly) {
    printInfo("Destination", destRegistry);
  }
  printInfo("Output", outputDir);
  if (scope) printInfo("Scope", scope);
  if (maxVersions) printInfo("Max versions", maxVersions.toString());
  if (sinceDate) printInfo("Since", sinceDate);
  await fs9.ensureDir(outputDir);
  const sourceAuthToken = await getAuthToken(sourceRegistry);
  if (sourceAuthToken) debug("Found auth token for source registry");
  const packagesToSync = /* @__PURE__ */ new Map();
  if (publishOnly) {
    const spinner = createSpinner("Scanning for existing tarballs...");
    const files = await fs9.readdir(outputDir);
    const tarballs2 = files.filter((f) => f.endsWith(".tgz"));
    for (const tarball of tarballs2) {
      try {
        const tarballPath = path6.join(outputDir, tarball);
        const info = await getPackageInfo(tarballPath);
        if (!packagesToSync.has(info.name)) {
          packagesToSync.set(info.name, { name: info.name, tarballs: [] });
        }
        packagesToSync.get(info.name).tarballs.push({
          version: info.version,
          path: tarballPath,
          name: info.name
        });
      } catch (e) {
        debug(`Could not read ${tarball}: ${e.message}`);
      }
    }
    spinner.succeed(`Found ${tarballs2.length} tarballs for ${packagesToSync.size} packages`);
  } else if (packageList) {
    const spinner = createSpinner("Reading package list...");
    let packageNames = [];
    if (await fs9.pathExists(packageList)) {
      const content = await fs9.readFile(packageList, "utf8");
      packageNames = content.split("\n").map((l) => l.trim()).filter((l) => l && !l.startsWith("#"));
    } else {
      packageNames = packageList.split(",").map((p) => p.trim());
    }
    for (const name of packageNames) {
      packagesToSync.set(name, { name });
    }
    spinner.succeed(`Loaded ${packagesToSync.size} packages from list`);
  } else {
    const spinner = createSpinner("Fetching package list from source...");
    try {
      const list = await listAllPackages(sourceRegistry, { scope, authToken: sourceAuthToken });
      for (const [name] of list) {
        packagesToSync.set(name, { name });
      }
      spinner.succeed(`Found ${packagesToSync.size} packages`);
    } catch (error) {
      spinner.fail("Failed to list packages");
      throw error;
    }
  }
  if (packagesToSync.size === 0) {
    console.log(chalk6.yellow("No packages to sync"));
    return { success: true, packages: 0, versions: 0, downloaded: 0, published: 0, skipped: 0, failed: 0 };
  }
  const downloadResults = { downloaded: 0, skipped: 0, failed: 0, errors: [] };
  const tarballs = [];
  if (!publishOnly) {
    const metaSpinner = createSpinner("Fetching metadata and downloading...");
    const limit = pLimit4(concurrency);
    let processed = 0;
    await Promise.all(
      Array.from(packagesToSync.entries()).map(
        ([name]) => limit(async () => {
          try {
            const metadata = await getPackageMetadata(name, sourceRegistry, { authToken: sourceAuthToken });
            if (!metadata?.versions) {
              processed++;
              return;
            }
            let versions = Object.keys(metadata.versions);
            if (sinceDate && metadata.time) {
              const sinceTime = new Date(sinceDate).getTime();
              versions = versions.filter((v) => {
                const vTime = metadata.time?.[v];
                return vTime && new Date(vTime).getTime() >= sinceTime;
              });
            }
            if (maxVersions && versions.length > maxVersions) {
              if (metadata.time) {
                versions.sort((a, b) => {
                  const timeA = new Date(metadata.time?.[a] || 0).getTime();
                  const timeB = new Date(metadata.time?.[b] || 0).getTime();
                  return timeB - timeA;
                });
              }
              versions = versions.slice(0, maxVersions);
            }
            for (const version of versions) {
              const versionData = metadata.versions[version];
              if (!versionData?.dist?.tarball) continue;
              const filename = generateFilename(name, version);
              const outputPath = path6.join(outputDir, filename);
              if (dryRun) {
                tarballs.push({ path: outputPath, name, version, dryRun: true });
                downloadResults.downloaded++;
                continue;
              }
              const result = await downloadTarball(versionData.dist.tarball, outputPath, { authToken: sourceAuthToken });
              if (result.status === Status.SUCCESS) {
                downloadResults.downloaded++;
                tarballs.push({ path: outputPath, name, version });
              } else if (result.status === Status.SKIPPED) {
                downloadResults.skipped++;
                tarballs.push({ path: outputPath, name, version });
              } else {
                downloadResults.failed++;
                downloadResults.errors.push({ ...result, name, version });
              }
            }
            processed++;
            metaSpinner.text = `Processing... (${processed}/${packagesToSync.size}) - Downloaded: ${downloadResults.downloaded}`;
          } catch (error) {
            debug(`Error processing ${name}: ${error.message}`);
            processed++;
          }
        })
      )
    );
    metaSpinner.succeed(`Download: \u2713 ${downloadResults.downloaded} | \u2298 ${downloadResults.skipped} | \u2717 ${downloadResults.failed}`);
  } else {
    for (const [, pkg] of packagesToSync) {
      if (pkg.tarballs) {
        tarballs.push(...pkg.tarballs);
      }
    }
  }
  const manifest = {
    timestamp: (/* @__PURE__ */ new Date()).toISOString(),
    source: sourceRegistry,
    destination: destRegistry,
    scope,
    totalPackages: packagesToSync.size,
    totalVersions: tarballs.length,
    downloaded: downloadResults.downloaded,
    skipped: downloadResults.skipped,
    failed: downloadResults.failed,
    tarballs: tarballs.map((t2) => ({ name: t2.name, version: t2.version, file: path6.basename(t2.path) }))
  };
  await fs9.writeJson(path6.join(outputDir, "sync-manifest.json"), manifest, { spaces: 2 });
  const publishResults = { published: 0, skipped: 0, failed: 0, errors: [] };
  if (!downloadOnly && tarballs.length > 0 && !dryRun) {
    const authSpinner = createSpinner("Verifying destination auth...");
    try {
      const username = await verifyAuth(destRegistry);
      authSpinner.succeed(`Authenticated as ${chalk6.bold(username)}`);
    } catch (error) {
      authSpinner.fail("Authentication failed");
      throw error;
    }
    const existsInDest = /* @__PURE__ */ new Set();
    if (skipExisting) {
      const checkLimit = pLimit4(CONCURRENCY.PRE_CHECK);
      await Promise.all(
        tarballs.map(
          (t2) => checkLimit(async () => {
            const result = await packageExists(t2.name, t2.version, destRegistry);
            if (result.status === Existence.EXISTS && result.certain) {
              existsInDest.add(`${t2.name}@${t2.version}`);
            }
          })
        )
      );
      publishResults.skipped = existsInDest.size;
    }
    const progress = new ProgressTracker("Publishing", tarballs.length, existsInDest.size);
    const publishLimit = pLimit4(Math.min(concurrency, CONCURRENCY.PUBLISH));
    await Promise.all(
      tarballs.map(
        (t2) => publishLimit(async () => {
          const packageId = `${t2.name}@${t2.version}`;
          if (skipExisting && existsInDest.has(packageId)) {
            return;
          }
          try {
            const result = await publishPackage(t2.path, destRegistry, { maxRetries: 2 });
            if (result.status === Status.SUCCESS) {
              publishResults.published++;
              progress.success();
            } else if (result.status === Status.SKIPPED) {
              publishResults.skipped++;
              progress.skip();
            } else {
              publishResults.failed++;
              publishResults.errors.push({ ...result, name: t2.name, version: t2.version });
              progress.fail();
            }
          } catch (error) {
            publishResults.failed++;
            publishResults.errors.push({
              status: Status.ERROR,
              package: packageId,
              name: t2.name,
              version: t2.version,
              error: error.message
            });
            progress.fail();
          }
        })
      )
    );
    progress.complete();
  } else if (dryRun) {
    console.log(chalk6.yellow(`
Dry run: Would publish ${tarballs.length} versions to ${destRegistry}`));
    publishResults.published = tarballs.length;
  }
  const report = {
    timestamp: (/* @__PURE__ */ new Date()).toISOString(),
    source: sourceRegistry,
    destination: destRegistry,
    dryRun,
    scope,
    packages: packagesToSync.size,
    versions: tarballs.length,
    download: downloadResults,
    publish: publishResults
  };
  await fs9.writeJson(
    path6.join(outputDir, dryRun ? "sync-dry-run-report.json" : "sync-report.json"),
    report,
    { spaces: 2 }
  );
  printSummary({
    packages: packagesToSync.size,
    versions: tarballs.length,
    downloaded: downloadResults.downloaded,
    published: publishResults.published,
    skipped: downloadResults.skipped + publishResults.skipped,
    failed: downloadResults.failed + publishResults.failed
  });
  const allErrors = [...downloadResults.errors, ...publishResults.errors];
  printErrors(allErrors);
  const success = downloadResults.failed === 0 && publishResults.failed === 0;
  console.log(success ? chalk6.green("\n\u2713 Sync completed successfully") : chalk6.yellow(`
\u26A0 Sync completed with errors`));
  return {
    success,
    packages: packagesToSync.size,
    versions: tarballs.length,
    downloaded: downloadResults.downloaded,
    published: publishResults.published,
    skipped: downloadResults.skipped + publishResults.skipped,
    failed: downloadResults.failed + publishResults.failed
  };
}

// src/commands/prune.ts
init_types();
init_constants();
init_registry();
init_lockfile();
import pLimit5 from "p-limit";
import chalk7 from "chalk";

// src/core/unpublisher.ts
init_types();
init_constants();
init_http();
init_logger();
import { exec as exec4 } from "child_process";
import { promisify as promisify4 } from "util";
var execAsync4 = promisify4(exec4);
async function unpublishVersion(name, version, registryUrl, options = {}) {
  const { maxRetries = RETRY.MAX_ATTEMPTS, dryRun = false } = options;
  const packageIdentifier = `${name}@${version}`;
  if (dryRun) {
    return { status: Status.SUCCESS, package: packageIdentifier, name, version, dryRun: true };
  }
  const spec = `"${name}@${version}"`;
  let lastError = null;
  for (let attempt = 1; attempt <= maxRetries; attempt++) {
    try {
      await execAsync4(`npm unpublish ${spec} --registry ${registryUrl} --force`, {
        timeout: TIMEOUTS.BASE
      });
      return { status: Status.SUCCESS, package: packageIdentifier, name, version, attempt };
    } catch (unpublishError) {
      lastError = unpublishError;
      const errorMessage = lastError.message || "";
      if (errorMessage.includes("404") || errorMessage.includes("not found") || errorMessage.includes("Not Found") || errorMessage.includes("cannot be found")) {
        return {
          status: Status.SKIPPED,
          package: packageIdentifier,
          name,
          version,
          reason: "Already absent (404)"
        };
      }
      if (errorMessage.includes("401") || errorMessage.includes("403") || errorMessage.includes("EUNAUTHORIZED")) {
        return {
          status: Status.ERROR,
          package: packageIdentifier,
          name,
          version,
          error: `Not authorized to unpublish (run: npm login --registry ${registryUrl})`
        };
      }
      const retryableErrors = [
        "timeout",
        "ETIMEDOUT",
        "ECONNRESET",
        "ENOTFOUND",
        "ECONNREFUSED",
        "socket hang up",
        "network timeout",
        "EAI_AGAIN",
        "429",
        "too many requests"
      ];
      const isRetryable = retryableErrors.some((e) => errorMessage.toLowerCase().includes(e.toLowerCase()));
      if (isRetryable && attempt < maxRetries) {
        const backoffTime = calculateBackoffDelay(attempt);
        debug(`Retry ${attempt}/${maxRetries} unpublishing ${packageIdentifier} in ${backoffTime}ms`);
        await sleep(backoffTime);
        continue;
      }
      break;
    }
  }
  return {
    status: Status.ERROR,
    package: packageIdentifier,
    name,
    version,
    error: lastError?.message?.split("\n")[0] || "Unknown error",
    attempt: maxRetries
  };
}

// src/commands/prune.ts
init_http();
init_logger();
init_validation();
init_progress();
var DEFAULTS2 = {
  lockfiles: ["pnpm-lock.yaml"],
  registryUrl: "http://localhost:4873",
  concurrency: CONCURRENCY.PUBLISH,
  pruneOrphans: false,
  keep: [],
  dryRun: true,
  debug: false
};
async function buildKeepSet(lockfiles) {
  const keep = /* @__PURE__ */ new Map();
  for (const lf of lockfiles) {
    await validateFile(lf);
    const { packages } = await parseLockfile(lf, { skipOptional: false });
    for (const [, pkg] of packages) {
      if (!keep.has(pkg.name)) keep.set(pkg.name, /* @__PURE__ */ new Set());
      keep.get(pkg.name).add(pkg.version);
    }
  }
  return keep;
}
async function fetchRegistryVersions(registryUrl, authToken, concurrency) {
  const packageList = await listAllPackages(registryUrl, { authToken });
  const result = /* @__PURE__ */ new Map();
  const limit = pLimit5(concurrency);
  await Promise.all(
    Array.from(packageList.keys()).map(
      (name) => limit(async () => {
        const metadata = await getPackageMetadata(name, registryUrl, { authToken });
        result.set(name, metadata?.versions ? Object.keys(metadata.versions) : []);
      })
    )
  );
  return result;
}
async function prunePackages(config = {}) {
  const finalConfig = { ...DEFAULTS2, ...config };
  const { lockfiles, registryUrl, concurrency, pruneOrphans, keep, dryRun, debug: debugEnabled } = finalConfig;
  if (debugEnabled) setDebugMode(true);
  if (!isValidUrl(registryUrl)) {
    throw new Error(`Invalid registry URL: ${registryUrl}`);
  }
  printHeader("Registry Prune");
  printInfo("Registry", registryUrl);
  printInfo("Lockfiles", lockfiles.join(", "));
  printInfo("Mode", dryRun ? chalk7.yellow("DRY-RUN (no deletions)") : chalk7.red("EXECUTE (will unpublish)"));
  if (pruneOrphans) printInfo("Orphans", `remove whole packages not in any lockfile (keep: ${keep.join(", ") || "none"})`);
  const keepSpinner = createSpinner("Parsing lockfiles...");
  const keepSet = await buildKeepSet(lockfiles);
  const keepVersionTotal = Array.from(keepSet.values()).reduce((s, v) => s + v.size, 0);
  keepSpinner.succeed(`Keep-set: ${keepSet.size} packages, ${keepVersionTotal} versions`);
  const regSpinner = createSpinner("Reading registry state...");
  const authToken = await getAuthToken(registryUrl);
  const registry = await fetchRegistryVersions(registryUrl, authToken, concurrency);
  const regVersionTotal = Array.from(registry.values()).reduce((s, v) => s + v.length, 0);
  regSpinner.succeed(`Registry: ${registry.size} packages, ${regVersionTotal} versions`);
  const toRemove = [];
  const orphanPackages = [];
  const keepOrphan = new Set(keep);
  for (const [name, versions] of registry) {
    const kept = keepSet.get(name);
    if (!kept) {
      if (pruneOrphans && !keepOrphan.has(name)) {
        orphanPackages.push(name);
        for (const v of versions) toRemove.push({ name, version: v });
      }
      continue;
    }
    for (const v of versions) {
      if (!kept.has(v)) toRemove.push({ name, version: v });
    }
  }
  const staleVersionRemovals = toRemove.length - orphanPackages.reduce((s, n) => s + (registry.get(n)?.length || 0), 0);
  console.log();
  console.log(chalk7.bold("Prune plan:"));
  console.log(`  Stale versions of kept packages: ${chalk7.cyan(staleVersionRemovals)}`);
  if (pruneOrphans) {
    console.log(`  Orphan packages (whole): ${chalk7.cyan(orphanPackages.length)}`);
  }
  console.log(`  Total versions to remove: ${chalk7.bold(toRemove.length)}`);
  if (debugEnabled && toRemove.length > 0) {
    for (const r of toRemove.slice(0, 50)) debug(`  - ${r.name}@${r.version}`);
    if (toRemove.length > 50) debug(`  ... and ${toRemove.length - 50} more`);
  }
  const stats = { total: toRemove.length, success: 0, skipped: 0, failed: 0, errors: [] };
  if (toRemove.length === 0) {
    console.log(chalk7.green("\n\u2713 Registry already matches the lockfile union - nothing to prune."));
    return { success: true, stats, planned: 0, orphanPackages };
  }
  if (dryRun) {
    console.log(chalk7.yellow(`
DRY-RUN: ${toRemove.length} versions would be removed. Re-run with --yes to execute.`));
    return { success: true, stats, planned: toRemove.length, orphanPackages };
  }
  const spinner = createSpinner(`Unpublishing ${toRemove.length} versions...`);
  const limit = pLimit5(concurrency);
  let processed = 0;
  await Promise.all(
    toRemove.map(
      (r) => limit(async () => {
        const res = await unpublishVersion(r.name, r.version, registryUrl);
        if (res.status === Status.SUCCESS) stats.success++;
        else if (res.status === Status.SKIPPED) stats.skipped++;
        else {
          stats.failed++;
          stats.errors.push(res);
        }
        processed++;
        spinner.text = `Unpublishing... (${processed}/${toRemove.length})  ok:${stats.success} skip:${stats.skipped} fail:${stats.failed}`;
      })
    )
  );
  if (stats.failed > 0) spinner.warn(`Pruned with ${stats.failed} failures`);
  else spinner.succeed(`Pruned ${stats.success} versions (${stats.skipped} already absent)`);
  if (stats.errors.length > 0) {
    console.log(chalk7.red("\nFailures:"));
    for (const e of stats.errors.slice(0, 20)) console.log(chalk7.red(`  ${e.package}: ${e.error}`));
    if (stats.errors.length > 20) console.log(chalk7.gray(`  ... and ${stats.errors.length - 20} more`));
  }
  return { success: stats.failed === 0, stats, planned: toRemove.length, orphanPackages };
}

// src/index.ts
init_registry_state();
init_lockfile();
init_registry();
init_logger();
init_cache();
init_http();
init_validation();
init_types();
init_constants();
export {
  BLOCKED_REGISTRIES,
  CACHE,
  CONCURRENCY,
  DEFAULTS,
  DEFAULT_CONFIG,
  Existence,
  LRUCache,
  PRERELEASE_PATTERNS,
  RETRY,
  SIZES,
  Status,
  TIMEOUTS,
  VERSION_TAG_PREFIX,
  buildVersionLookup,
  calculateTimeout,
  clearAuthCache,
  clearExistenceCache,
  constructTarballUrl,
  debug,
  detectPrereleaseTag,
  downloadPackage,
  downloadTarball,
  exportRegistryState,
  fetchDependencies,
  filterMissingPackages,
  generateFilename,
  generateVersionTag,
  getAuthToken,
  getCacheStats,
  getFileSizeString,
  getPackageInfo,
  getPackageInfoSimple,
  getPackageMetadata,
  httpRequest,
  isPublicRegistry,
  isValidUrl,
  isValidVersion,
  listAllPackages,
  loadRegistryState,
  packageExists,
  parseLockfile,
  parsePackageKey,
  prunePackages,
  publishPackage,
  publishPackages,
  registryStateFromLockfile,
  setDebugMode,
  syncRegistries,
  unpublishVersion,
  validateDirectory,
  validateFile,
  validateRegistryUrl,
  verifyAuth
};
//# sourceMappingURL=index.js.map