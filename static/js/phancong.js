document.addEventListener("DOMContentLoaded", function () {
    const assignForm = document.getElementById("assignForm");
    const warehouseSelect = document.getElementById("assignWarehouse");
    const staffSelect = document.getElementById("assignStaff");
    const fromDateInput = document.getElementById("assignFromDate");
    const assignTableBody = document.querySelector("#assignTable tbody");
    const btnFocusAssign = document.getElementById("btnFocusAssign");

    btnFocusAssign.addEventListener("click", function () {
        warehouseSelect.focus();
    });

    function formatDateVN(isoDate) {
        if (!isoDate) return "";
        const parts = isoDate.split("-");
        return parts.length === 3 ? `${parts[2]}/${parts[1]}/${parts[0]}` : isoDate;
    }

    assignForm.addEventListener("submit", function (e) {
        e.preventDefault();

        const warehouse = warehouseSelect.value;
        const [staffName, staffRole, initials] = staffSelect.value.split("|");
        const formattedDate = formatDateVN(fromDateInput.value);

        const newRow = document.createElement("tr");
        newRow.innerHTML = `
            <td>${warehouse}</td>
            <td>
                <span class="staff-cell">
                    <span class="mini-avatar">${initials}</span> ${staffName}
                </span>
            </td>
            <td>${staffRole}</td>
            <td>${formattedDate}</td>
            <td><span class="badge badge-success">Hoạt động</span></td>
        `;

        assignTableBody.prepend(newRow);
    });
});