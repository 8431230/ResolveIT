/* ==========================================================================
   ResolveIT Interactive UI Helpers
   ========================================================================== */

document.addEventListener("DOMContentLoaded", () => {
    // 1. Mobile sidebar drawer
    const menuToggle = document.getElementById("menuToggle");
    const sidebar = document.getElementById("appSidebar");
    const overlay = document.getElementById("sidebarOverlay");

    if (menuToggle && sidebar && overlay) {
        const closeSidebar = () => {
            sidebar.classList.remove("open");
            overlay.classList.remove("open");
        };

        menuToggle.addEventListener("click", () => {
            sidebar.classList.toggle("open");
            overlay.classList.toggle("open");
        });

        overlay.addEventListener("click", closeSidebar);
    }

    // 2. Password visibility toggles
    document.querySelectorAll("[data-toggle-password]").forEach((btn) => {
        btn.addEventListener("click", () => {
            const targetId = btn.getAttribute("data-toggle-password");
            const input = document.getElementById(targetId);
            if (!input) return;
            const isPassword = input.type === "password";
            input.type = isPassword ? "text" : "password";
            btn.setAttribute("aria-label", isPassword ? "Hide password" : "Show password");
            btn.textContent = isPassword ? "Hide" : "Show";
        });
    });

    // 3. Description live character counter
    const descField = document.getElementById("complaintDescription");
    const charCount = document.getElementById("descCharCount");
    if (descField && charCount) {
        const updateCount = () => {
            charCount.textContent = `${descField.value.length} / 2000 characters`;
        };
        updateCount();
        descField.addEventListener("input", updateCount);
    }

    // 4. Ticket detail modal (User Dashboard)
    const modal = document.getElementById("ticketModal");
    if (modal) {
        const closeBtn = document.getElementById("modalCloseBtn");
        const closeFooterBtn = document.getElementById("modalCloseFooterBtn");

        const closeModal = () => modal.classList.remove("open");

        if (closeBtn) closeBtn.addEventListener("click", closeModal);
        if (closeFooterBtn) closeFooterBtn.addEventListener("click", closeModal);
        modal.addEventListener("click", (e) => {
            if (e.target === modal) closeModal();
        });
        document.addEventListener("keydown", (e) => {
            if (e.key === "Escape" && modal.classList.contains("open")) {
                closeModal();
            }
        });

        document.querySelectorAll("[data-ticket-view]").forEach((btn) => {
            btn.addEventListener("click", () => {
                const setText = (id, value) => {
                    const el = document.getElementById(id);
                    if (el) el.textContent = value || "-";
                };
                const ticketId = btn.dataset.id;
                setText("modalTicketId", `#${ticketId}`);
                setText("modalTicketTitle", btn.dataset.title);
                setText("modalTicketCategory", btn.dataset.category);
                setText("modalTicketPriority", `Priority: ${btn.dataset.priority}`);
                setText("modalTicketStatus", btn.dataset.status);
                setText("modalTicketDate", btn.dataset.date);
                setText("modalTicketDescription", btn.dataset.description);

                const assignedWrap = document.getElementById("modalAssignedRow");
                if (assignedWrap) {
                    if (btn.dataset.assigned) {
                        assignedWrap.style.display = "block";
                        setText("modalTicketAssigned", btn.dataset.assigned);
                    } else {
                        assignedWrap.style.display = "none";
                    }
                }

                const respWrap = document.getElementById("modalResponseSection");
                if (respWrap) {
                    if (btn.dataset.response && btn.dataset.response.trim() !== "") {
                        respWrap.style.display = "block";
                        setText("modalTicketResponse", btn.dataset.response);
                    } else {
                        respWrap.style.display = "none";
                    }
                }

                const resWrap = document.getElementById("modalResolutionSection");
                if (resWrap) {
                    if (btn.dataset.resolution && btn.dataset.resolution.trim() !== "") {
                        resWrap.style.display = "block";
                        setText("modalTicketResolution", btn.dataset.resolution);
                    } else {
                        resWrap.style.display = "none";
                    }
                }

                const fullLink = document.getElementById("modalFullTicketLink");
                if (fullLink && btn.dataset.detailUrl) {
                    fullLink.setAttribute("href", btn.dataset.detailUrl);
                }

                modal.classList.add("open");
            });
        });
    }
});
