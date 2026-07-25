const fs = require("fs");
const path = require("path");

const projectRoot = path.resolve(__dirname, "..");
const sources = {};

function toDisk(importPath) {
    if (importPath.startsWith("@")) {
        return path.join(projectRoot, "node_modules", importPath);
    }
    return path.join(projectRoot, importPath);
}

function add(importPath) {
    if (sources[importPath]) return;

    const filename = toDisk(importPath);

    const content = fs.readFileSync(filename, "utf8");

    sources[importPath] = { content };

    const regex = /import\s+(?:[^"]+\s+from\s+)?"([^"]+)";/g;

    let match;

    while ((match = regex.exec(content)) !== null) {

        let child = match[1];

        if (child.startsWith(".")) {

            const base = path.dirname(importPath);

            child = path
                .normalize(path.join(base, child))
                .replace(/\\/g, "/");

        } else if (child.startsWith("@")) {

            // leave as-is

        }

        add(child);
    }
}

add("contracts/ProphixySBT.sol");

fs.writeFileSync(
    "standard-input-full.json",
    JSON.stringify({
        language: "Solidity",
        sources,
        settings: {
            optimizer: {
                enabled: true,
                runs: 200
            },
            outputSelection: {
                "*": {
                    "*": [
                        "abi",
                        "evm.bytecode",
                        "metadata"
                    ]
                }
            }
        }
    }, null, 2)
);

console.log("Generated", Object.keys(sources).length, "source files.");
