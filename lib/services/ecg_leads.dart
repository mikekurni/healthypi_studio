/// Einthoven and Goldberger derived limb leads.
///
/// The board measures lead I and lead II. Lead III and the augmented leads are
/// computed from them and are never assumed to be on the wire.
library;

Map<String, double> deriveLimbLeads(double leadI, double leadII) => {
      'lead_iii': leadII - leadI,
      'avr': -(leadI + leadII) / 2,
      'avl': leadI - leadII / 2,
      'avf': leadII - leadI / 2,
    };
