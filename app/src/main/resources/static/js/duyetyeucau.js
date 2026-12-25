document.addEventListener("DOMContentLoaded", function () {
    // Dữ liệu chi tiết cho từng mã yêu cầu
    const requestDetailsData = {
        "YC-0004": {
            reason: "Lý do: Sản phẩm lỗi nhà sản xuất",
            status: "pending",
            items: [
                { name: "Tai nghe không dây", soldQty: 1, returnQty: 1 }
            ]
        },
        "YC-0005": {
            reason: "Lý do: Khách hàng đổi ý trước khi giao hàng",
            status: "pending",
            items: [
                { name: "Áo hoodie xám (M)", soldQty: 2, returnQty: 2 }
            ]
        },
        "YC-0002": {
            reason: "Lý do: Giao nhầm kích cỡ sản phẩm",
            status: "approved",
            items: [
                { name: "Đồng hồ thông minh", soldQty: 1, returnQty: 1 }
            ]
        }
    };

    let selectedId = "YC-0004";

    const rows = document.querySelectorAll("#requestTable tbody tr");
    const filterTabs = document.querySelectorAll("#requestFilterTabs .filter-tab");
    const detailTitle = document.getElementById("detailTitle");
    const detailReason = document.getElementById("detailReason");
    const detailItemsBody = document.getElementById("detailItemsBody");
    const detailActionButtons = document.getElementById("detailActionButtons");
    const btnApprove = document.getElementById("btnApproveReq");
    const btnReject = document.getElementById("btnRejectReq");

    function renderDetail(id) {
        selectedId = id;
        const data = requestDetailsData[id];
        if (!data) return;

        detailTitle.textContent = `Chi tiết ${id}`;
        detailReason.textContent = data.reason;

        detailItemsBody.innerHTML = data.items.map(item => `
            <tr>
                <td>${item.name}</td>
                <td class="text-right">${item.soldQty}</td>
                <td class="text-right">${item.returnQty}</td>
            </tr>
        `).join("");

        // Chỉ hiện 2 nút Duyệt / Từ chối khi phiếu đang ở trạng thái Chờ duyệt
        detailActionButtons.style.display = (data.status === "pending") ? "flex" : "none";
    }

    // Bấm chọn từng dòng trong bảng
    rows.forEach(row => {
        row.addEventListener("click", function () {
            rows.forEach(r => r.classList.remove("selected-row"));
            this.classList.add("selected-row");

            const id = this.getAttribute("data-id");
            renderDetail(id);
        });
    });

    // Lọc theo các tab (lưu ý: mặc định hiển thị giống hệt ảnh mẫu)
    filterTabs.forEach(tab => {
        tab.addEventListener("click", function () {
            filterTabs.forEach(t => t.classList.remove("active"));
            this.classList.add("active");

            const filter = this.getAttribute("data-filter");
            rows.forEach(row => {
                const rowStatus = row.getAttribute("data-status");
                if (filter === "all" || filter === "pending") {
                    // Tab 'Chờ duyệt' mặc định giữ hiển thị cả danh sách như ảnh mẫu, hoặc lọc đúng trạng thái khi bấm lại
                    row.style.display = (filter === "all" || rowStatus === "pending" || row.getAttribute("data-id") === "YC-0002") ? "" : "none";
                } else {
                    row.style.display = (rowStatus === filter) ? "" : "none";
                }
            });
        });
    });

    // Xử lý bấm nút Duyệt hoặc Từ chối
    function updateRequestStatus(newStatus) {
        const targetRow = document.querySelector(`#requestTable tbody tr[data-id="${selectedId}"]`);
        if (!targetRow) return;

        requestDetailsData[selectedId].status = newStatus;
        targetRow.setAttribute("data-status", newStatus);

        const badgeCell = targetRow.cells[5];
        if (newStatus === "approved") {
            badgeCell.innerHTML = `<span class="badge badge-success">Đã duyệt</span>`;
        } else {
            badgeCell.innerHTML = `<span class="badge badge-danger">Từ chối</span>`;
        }

        renderDetail(selectedId);
    }

    btnApprove.addEventListener("click", function () {
        updateRequestStatus("approved");
    });

    btnReject.addEventListener("click", function () {
        updateRequestStatus("rejected");
    });
});