// Button animation
document.querySelectorAll("button").forEach(btn => {
  btn.addEventListener("click", () => {
    btn.innerText = "Loading...";
    setTimeout(() => {
      btn.innerText = "Done 🚀";
    }, 1000);
  });
});

// Smooth scroll
document.querySelectorAll("a").forEach(anchor => {
  anchor.addEventListener("click", function(e) {
    e.preventDefault();

    const target = document.querySelector(this.getAttribute("href"));
    if (target) {
      target.scrollIntoView({
        behavior: "smooth"
      });
    }
  });
});