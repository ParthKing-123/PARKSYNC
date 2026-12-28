import { Request, Response } from 'express';
import { prisma } from '../../index';
import { verifyIndianVehicle } from './vehicle-verify.service';

export const verifyVehicleDetails = async (req: Request, res: Response): Promise<void> => {
  try {
    const { plateNumber, registrationNumber, chassisNumber, make, model } = req.body || {};
    const plate = String(plateNumber || registrationNumber || '').trim();
    if (!plate) {
      res.status(400).json({ error: 'License plate number is required' });
      return;
    }
    const result = await verifyIndianVehicle({
      plateNumber: plate,
      chassisNumber: chassisNumber ? String(chassisNumber) : undefined,
      make: make ? String(make) : undefined,
      model: model ? String(model) : undefined,
    });
    res.json(result);
  } catch (error) {
    console.error('Error in verifyVehicleDetails:', error);
    res.status(500).json({ error: 'Vehicle verification failed' });
  }
};

export const getVehicleModels = async (req: Request, res: Response): Promise<void> => {
  try {
    const models = await prisma.vehicleModel.findMany({
      orderBy: [{ make: 'asc' }, { model: 'asc' }]
    });
    res.json(models);
  } catch (error) {
    res.status(500).json({ error: 'Internal server error' });
  }
};

export const getUserVehicles = async (req: Request, res: Response): Promise<void> => {
  try {
    const userId = (req as any).user.userId;
    const vehicles = await prisma.vehicle.findMany({
      where: { userId },
      include: { vehicleModel: true }
    });
    res.json(vehicles);
  } catch (error) {
    res.status(500).json({ error: 'Internal server error' });
  }
};

export const addUserVehicle = async (req: Request, res: Response): Promise<void> => {
  try {
    const userId = (req as any).user.userId;
    const { vehicleModelId, registrationNumber, vehicleColor, isPrimary, make, model, vehicleType } = req.body;

    if (!registrationNumber) {
      res.status(400).json({ error: 'registrationNumber is required' });
      return;
    }

    let resolvedModelId = vehicleModelId;
    if (!resolvedModelId) {
      const mMake = String(make || 'Standard').trim();
      const mModel = String(model || 'Car').trim();
      let found = await prisma.vehicleModel.findFirst({
        where: { make: { equals: mMake, mode: 'insensitive' }, model: { equals: mModel, mode: 'insensitive' } },
      });
      if (!found) {
        found = await prisma.vehicleModel.create({
          data: {
            make: mMake,
            model: mModel,
            vehicleType: String(vehicleType || 'Car'),
            lengthMm: 4200,
            widthMm: 1780,
            heightMm: 1550,
          },
        });
      }
      resolvedModelId = found.id;
    }

    // If making this primary, unset other primaries
    if (isPrimary) {
      await prisma.vehicle.updateMany({
        where: { userId, isPrimary: true },
        data: { isPrimary: false }
      });
    }

    const vehicle = await prisma.vehicle.create({
      data: {
        userId,
        vehicleModelId: resolvedModelId,
        registrationNumber,
        vehicleColor,
        isPrimary: isPrimary || false
      },
      include: { vehicleModel: true }
    });

    res.json(vehicle);
  } catch (error) {
    res.status(500).json({ error: 'Internal server error' });
  }
};

export const removeUserVehicle = async (req: Request, res: Response): Promise<void> => {
  try {
    const userId = (req as any).user.userId;
    const id = String(req.params.id);

    const vehicle = await prisma.vehicle.findUnique({ where: { id } });

    if (!vehicle || vehicle.userId !== userId) {
      res.status(404).json({ error: 'Vehicle not found' });
      return;
    }

    await prisma.vehicle.delete({ where: { id } });
    res.json({ success: true });
  } catch (error) {
    res.status(500).json({ error: 'Internal server error' });
  }
};
