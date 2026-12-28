import { Router, Request, Response, NextFunction } from 'express';
import { sendOtp, verifyOtp, loginWithPhone, loginWithPassword, registerProfile, getMe, updateMe } from './auth.controller';
import { authenticate } from '../../middleware/auth.middleware';

const router = Router();

// Simple in-memory rate limiter for OTP dispatch (max 5 requests per phone/IP per 15 min)
const otpAttempts = new Map<string, number[]>();
const otpRateLimiter = (req: Request, res: Response, next: NextFunction): void => {
  const key = `${req.ip || 'unknown'}:${String(req.body?.phone || '').replace(/\D/g, '')}`;
  const now = Date.now();
  const windowMs = 15 * 60 * 1000;
  const recent = (otpAttempts.get(key) || []).filter((t) => now - t < windowMs);
  if (recent.length >= 5) {
    res.status(429).json({ error: 'Too many OTP requests. Please try again after 15 minutes.' });
    return;
  }
  recent.push(now);
  otpAttempts.set(key, recent);
  next();
};

// OTP Endpoints powered by MessageCentral
router.post('/send-otp', otpRateLimiter, sendOtp);
router.post('/verify', verifyOtp);

// Direct Phone Login (no OTP required for registered users)
router.post('/login-phone', loginWithPhone);

// Standard Password Authentication & Profile Registration
router.post('/login-password', loginWithPassword);
router.post('/register-profile', registerProfile);

router.get('/me', authenticate, getMe);
router.patch('/me', authenticate, updateMe);

export default router;
