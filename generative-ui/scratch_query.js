const { query, closePool } = require('./server/utils/db');

async function checkAssignments() {
    try {
        const assignments = await query('SELECT * FROM gradebook_assignments ORDER BY assignment_id DESC LIMIT 5');
        console.log('Latest 5 assignments in the database:');
        console.table(assignments);
    } catch (error) {
        console.error('Error fetching assignments:', error);
    } finally {
        await closePool();
    }
}

checkAssignments();
