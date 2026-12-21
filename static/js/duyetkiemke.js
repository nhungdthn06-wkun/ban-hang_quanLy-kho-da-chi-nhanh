document.addEventListener("DOMContentLoaded", function () {
    const auditItems = {
        "KK-0004": [
            { name: "Áo hoodie xám (M)", book: 3, actual: 2, diff: -1 },
            { name: "Đồng hồ thông minh", book: 8, actual: 9, diff: 1 }
        ],
        "KK-0003": [
            { name: "Tai nghe không dây", book: 6, actual: 5, diff: -1 },
            { name: "Ốp lưng điện thoại", book: 64, actual: 64, diff: 0 }
        ]
    };

    const listRows = document.querySelectorAll("#auditListTable tbody tr");
    const detailTitle = document.getElementById("auditDetailTitle");
    const detailTbody = document.querySelector("#auditDetailTable tbody");
    const detailActions = document.getElementById("auditDetailActions");

    let activeCode = "KK-0004";

    function renderDetail(code) {
        activeCode = code;
        detailTitle.textContent = `Chi tiết ${code}`;
        const items = auditItems[code] || [];

        detailTbody.innerHTML = items.map(item => {
            let diffClass = "text-muted";
            let diffText = "0";
            if (item.diff > 0) {
                diffClass = "text-green";
                diffText = `+${item.diff}`;
            } else if (item.diff < 0) {
                diffClass = "text-red";
                diffText = `${item.diff}`;
            }
            return `
                <tr>
                    <td>${item.name}</td>
                    <td class="text-right">${item.book}</td>
                    <td class="text-right">${item.actual}</td>
                    <td class="text-right ${diffClass}">${diffText}</td>
                </tr>
            `;
        }).join("");

        const activeRow = document.querySelector(`#auditListTable tbody tr[data-code="${code}"]`);
        const status = activeRow ? activeRow.getAttribute("data-status") : "approved";
        detailActions.style.display = status === "pending" ? "flex" : "none";
    }

    listRows.forEach(row => {
        row.addEventListener("click", function () {
            listRows.forEach(r => r.classList.remove("selected-row"));
            this.classList.add("selected-row");
            renderDetail(this.getAttribute("data-code"));
        });
    });

    document.getElementById("btnApproveAudit").addEventListener("click", function () {
        const row = document.querySelector(`#auditListTable tbody tr[data-code="${activeCode}"]`);
        if (row) {
            row.setAttribute("data-status", "approved");
            row.cells[4].innerHTML = `<span class="badge badge-success">Đã duyệt</span>`;
        }
        detailActions.style.display = "none";
        alert(`Đã duyệt phiếu kiểm kê ${activeCode} và ghi giao dịch KIEM_KE vào sổ tồn!`);
    });

    document.getElementById("btnRejectAudit").addEventListener("click", function () {
        const row = document.querySelector(`#auditListTable tbody tr[data-code="${activeCode}"]`);
        if (row) {
            row.setAttribute("data-status", "rejected");
            row.cells[4].innerHTML = `<span class="badge badge-danger">Từ chối</span>`;
        }
        detailActions.style.display = "none";
        alert(`Đã từ chối phiếu kiểm kê ${activeCode}.`);
    });
});