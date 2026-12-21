document.addEventListener("DOMContentLoaded", function () {
    const actualInputs = document.querySelectorAll(".actual-qty-input");

    actualInputs.forEach(input => {
        input.addEventListener("input", function () {
            const row = this.closest("tr");
            const systemQty = parseInt(row.getAttribute("data-system-qty"), 10) || 0;
            const actualQty = parseInt(this.value, 10) || 0;
            const diff = actualQty - systemQty;
            const diffCell = row.querySelector(".diff-cell");

            diffCell.classList.remove("text-green", "text-red", "text-muted");

            if (diff > 0) {
                diffCell.textContent = `+${diff}`;
                diffCell.classList.add("text-green");
            } else if (diff < 0) {
                diffCell.textContent = `${diff}`;
                diffCell.classList.add("text-red");
            } else {
                diffCell.textContent = "0";
                diffCell.classList.add("text-muted");
            }
        });
    });
});