
const express = require("express");
const helmet = require("helmet");

const app = express();

const employeeRoutes = require("./routes/employee.routes");
const errorHandler = require("./middleware/error.middleware");

// Disable Express version disclosure
app.disable("x-powered-by");

// Configure security headers
app.use(
    helmet({
        contentSecurityPolicy: {
            directives: {
                defaultSrc: ["'none'"],
                frameAncestors: ["'none'"],
                formAction: ["'self'"],
                baseUri: ["'self'"]
            }
        },
        crossOriginResourcePolicy: {
            policy: "same-origin"
        },
        xContentTypeOptions: true,
        referrerPolicy: {
            policy: "strict-origin-when-cross-origin"
        }
    })
);

// Restrict unnecessary browser features
app.use((req, res, next) => {
    res.setHeader(
        "Permissions-Policy",
        "camera=(), microphone=(), geolocation=()"
    );
    next();
});

// Prevent caching of API responses
app.use("/api", (req, res, next) => {
    res.setHeader("Cache-Control", "no-store");
    next();
});

app.use(express.json());

app.get("/health", (req, res) => {
    res.status(200).json({
        status: "UP",
        message: "Employee API is running"
    });
});

app.use("/api/employees", employeeRoutes);

app.use(errorHandler);

module.exports = app;
