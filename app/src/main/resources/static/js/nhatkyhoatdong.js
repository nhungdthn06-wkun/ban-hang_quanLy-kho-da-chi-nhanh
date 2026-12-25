document.addEventListener("DOMContentLoaded", function () {
    const tableFilter = document.getElementById("logTableFilter");
    const actionFilter = document.getElementById("logActionFilter");
    const tableRows = document.querySelectorAll("#auditLogsTable tbody tr");

    function filterLogs() {
        const selectedTable = tableFilter.value;
        const selectedAction = actionFilter.value;

        tableRows.forEach(row => {
            const tblName = row.cells[2].textContent.trim();
            const actName = row.cells[3].textContent.trim();

            const matchTbl = selectedTable === "all" || tblName === selectedTable;
            const matchAct = selectedAction === "all" || actName === selectedAction;
            row.style.display = (matchTbl && matchAct) ? "" : "none";
        });
    }

    tableFilter.addEventListener("change", filterLogs);
    actionFilter.addEventListener("change", filterLogs);
});