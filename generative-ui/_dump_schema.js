/**
 * Dump the full opensis database schema to Guide/DB_SCHEMA.txt
 * Run: node _dump_schema.js
 */
require('dotenv').config();
const mysql = require('mysql2/promise');
const fs = require('fs');
const path = require('path');

(async () => {
    const pool = mysql.createPool({
        host: process.env.DB_HOST || 'localhost',
        user: process.env.DB_USER || 'root',
        password: process.env.DB_PASSWORD || '',
        database: process.env.DB_NAME || 'opensis',
        port: parseInt(process.env.DB_PORT || '3306')
    });

    const [tables] = await pool.execute('SHOW TABLES');
    const tableNames = tables.map(r => Object.values(r)[0]);

    let output = `# opensis Database Schema\n`;
    output += `# Generated: ${new Date().toISOString()}\n`;
    output += `# Tables: ${tableNames.length}\n`;
    output += `${'='.repeat(70)}\n\n`;

    for (const table of tableNames) {
        const [cols] = await pool.execute(`DESCRIBE \`${table}\``);
        output += `── ${table} ──\n`;
        for (const col of cols) {
            const nullable = col.Null === 'YES' ? 'NULL' : 'NOT NULL';
            const key = col.Key === 'PRI' ? ' [PK]' : col.Key === 'MUL' ? ' [FK]' : col.Key === 'UNI' ? ' [UQ]' : '';
            const def = col.Default !== null ? ` DEFAULT ${col.Default}` : '';
            output += `  ${col.Field.padEnd(35)} ${col.Type.padEnd(25)} ${nullable}${key}${def}\n`;
        }
        output += `\n`;
    }

    const outPath = path.join(__dirname, '..', 'Guide', 'DB_SCHEMA.txt');
    fs.writeFileSync(outPath, output, 'utf8');
    console.log(`Schema written to ${outPath} (${tableNames.length} tables)`);

    await pool.end();
})();
