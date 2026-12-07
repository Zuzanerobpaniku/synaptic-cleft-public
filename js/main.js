"use strict";

const pages = [
    "home",
    "proximity",
    "resonance",
    "architecture",
    "sources"
];

const navigation = document.getElementById("navigation");
const menuToggle = document.getElementById("menu-toggle");

function closeMenu() {
    navigation.classList.remove("open");
    menuToggle.setAttribute("aria-expanded", "false");
}

function showPage() {

    const requested = window.location.hash.slice(1) || "home";
    const scrollToWorks = requested === "works";

    const pageId = scrollToWorks
        ? "home"
        : pages.includes(requested)
            ? requested
            : "home";

    document.querySelectorAll(".page").forEach(page => {
        page.classList.toggle("active", page.id === pageId);
    });

    document.querySelectorAll("nav a").forEach(link => {

        const active = link.getAttribute("href") === "#" + pageId;

        link.classList.toggle("active", active);

        if (active) {
            link.setAttribute("aria-current", "page");
        } else {
            link.removeAttribute("aria-current");
        }

    });

    const titles = {
        home: "Synaptická štrbina",
        proximity: "Synaptická proximita",
        resonance: "Synaptická rezonancia",
        architecture: "Synaptická architektúra",
        sources: "Vedecké zdroje a biologické dáta"
    };

    document.title = titles[pageId] + " | Zuzana Vyšňová";

    closeMenu();

    if (scrollToWorks) {

        requestAnimationFrame(() => {
            document.getElementById("works").scrollIntoView({
                behavior: window.matchMedia(
                    "(prefers-reduced-motion: reduce)"
                ).matches ? "auto" : "smooth"
            });
        });

    } else {

        window.scrollTo({
            top: 0,
            behavior: "instant"
        });

    }

    window.dispatchEvent(
        new CustomEvent("installationchange", {
            detail: { page: pageId }
        })
    );

    console.log("ACTIVE PAGE:", pageId);
}

menuToggle.addEventListener("click", () => {

    const isOpen = navigation.classList.toggle("open");

    menuToggle.setAttribute(
        "aria-expanded",
        String(isOpen)
    );

});

window.addEventListener("hashchange", showPage);

showPage();

console.log("SYNAPTIC CLEFT — INTERFACE INITIALIZED");