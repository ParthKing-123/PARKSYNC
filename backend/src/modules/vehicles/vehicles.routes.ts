import { Router } from 'express';
import {
  getVehicleModels,
  getUserVehicles,
  addUserVehicle,
  removeUserVehicle,
  verifyVehicleDetails,
} from './vehicles.controller';
import { authenticate } from '../../middleware/auth.middleware';

const router = Router();

router.get('/models', getVehicleModels);
// Free license plate & chassis verification (NHTSA vPIC + Indian RTO/WMI)
router.post('/verify', verifyVehicleDetails);

router.get('/', authenticate, getUserVehicles);
router.post('/', authenticate, addUserVehicle);
router.delete('/:id', authenticate, removeUserVehicle);

export default router;
