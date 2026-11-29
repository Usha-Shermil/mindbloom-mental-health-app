import jwt from "jsonwebtoken";
import User from "../models/User.js";

export const protect = async (req, res, next) => {
  let token;

  try {
    if (
      req.headers.authorization &&
      req.headers.authorization.startsWith("Bearer")
    ) {
      token = req.headers.authorization.split(" ")[1];

      const decoded = jwt.verify(token, process.env.JWT_SECRET);

      req.user = await User.findById(decoded.id).select("-password");

      if (!req.user) return res.status(401).json({ message: "Account no longer exists" });
      return next();
    }

    if (!token) {
      return res.status(401).json({
        message: "Not authorized, no token"
      });
    }

  } catch (error) {
    console.log("Auth error:", error.message);
    return res.status(401).json({
      message: "Not authorized, token failed"
    });
  }
};