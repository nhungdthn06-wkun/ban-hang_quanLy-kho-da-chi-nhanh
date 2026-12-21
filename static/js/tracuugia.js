document.addEventListener("DOMContentLoaded", function () {
    const searchInput = document.getElementById("priceSearchInput");
    const tableRows = document.querySelectorAll("#priceTable tbody tr");

    searchInput.addEventListener("input", function () {
        const keyword = searchInput.value.trim().toLowerCase();

        tableRows.forEach(row => {
            const sku = row.cells[0].textContent.toLowerCase();
            const productName = row.cells[1].textContent.toLowerCase();
            const category = row.cells[2].textContent.toLowerCase();

            const isMatch = sku.includes(keyword) || productName.includes(keyword) || category.includes(keyword);
            row.style.display = isMatch ? "" : "none";
        });
    });
});
// ================= KÍCH HOẠT TÌM KIẾM & LỌC NGÀY TRANG TRA CỨU GIÁ =================
document.addEventListener("DOMContentLoaded", function () {
    const pageTitle = document.querySelector(".page-title, h1")?.textContent.trim();
    const tableBody = document.querySelector(".data-table tbody");
    if (!tableBody || pageTitle !== "Tra cứu giá") return;

    const searchInput = document.querySelector('.main-content input[placeholder*="Tìm theo mã"]');
    const dateInput = document.querySelector('.main-content input[type="date"]');
    if (!searchInput) return;

    function normalizeText(str) {
        return (str || "")
            .toLowerCase()
            .normalize("NFD")
            .replace(/[\u0300-\u036f]/g, "")
            .replace(/đ/g, "d")
            .trim();
    }

    function parseVNDate(ddmmyyyy) {
        const parts = (ddmmyyyy || "").trim().split("/");
        if (parts.length !== 3) return null;
        return `${parts[2]}-${parts[1].padStart(2, "0")}-${parts[0].padStart(2, "0")}`;
    }

    function filterPriceTable() {
        const keyword = normalizeText(searchInput.value);
        const selectedDate = dateInput?.value || ""; // yyyy-mm-dd
        const rows = Array.from(tableBody.querySelectorAll("tr")).filter(r => r.id !== "priceEmptyRow");

        let visibleCount = 0;

        rows.forEach(row => {
            const cells = row.querySelectorAll("td");
            if (cells.length < 5) return;

            const sku = normalizeText(cells[0].textContent);
            const name = normalizeText(cells[1].textContent);
            const category = normalizeText(cells[2].textContent);
            const effectiveDate = parseVNDate(cells[4].textContent);

            const matchText = !keyword || sku.includes(keyword) || name.includes(keyword) || category.includes(keyword);
            const matchDate = !selectedDate || !effectiveDate || effectiveDate <= selectedDate;

            if (matchText && matchDate) {
                row.style.display = "";
                visibleCount++;
            } else {
                row.style.display = "none";
            }
        });

        let emptyRow = document.getElementById("priceEmptyRow");
        if (visibleCount === 0) {
            if (!emptyRow) {
                emptyRow = document.createElement("tr");
                emptyRow.id = "priceEmptyRow";
                emptyRow.innerHTML = `<td colspan="5" style="text-align:center;padding:20px;color:#64748b;">Không tìm thấy sản phẩm khớp với điều kiện tra cứu.</td>`;
                tableBody.appendChild(emptyRow);
            }
        } else if (emptyRow) {
            emptyRow.remove();
        }
    }

    searchInput.addEventListener("input", filterPriceTable);
    if (dateInput) {
        dateInput.addEventListener("change", filterPriceTable);
    }
});