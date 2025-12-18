clear all
close all

% ac = 'A320-200.xml';
% setting = 'settings_A320-200.xml';

% ac = 'A320-200HybridTest.xml';
% setting = 'settings_A320-200HybridTest.xml';

% ac = 'A320-200NovAirConv.xml';
% setting = 'settings_A320-200NovAir.xml';

% ac = 'A320-200_obert.xml';
% setting = 'settings_A320-200_obert.xml';

% ac = 'A380-800.xml';
% setting = 'settings_A380-800.xml';

% ac = 'B737-800.xml';
% setting = 'settings_B737-800.xml';

% ac = 'B777-300.xml';
% setting = 'settings_B777-300.xml';

% ac = 'B767-300ER.xml';
% setting = 'settings_B767-300ER.xml';

% ac = 'A330-200.xml';
% setting = 'settings_A330-200.xml';

% ac = 'A330-300.xml';
% setting = 'settings_A330-300.xml';

% ac = 'A340-300.xml';
% setting = 'settings_A340-300.xml';

% ac = 'B747-400.xml';

% ac = 'B747-100.xml';
% setting = 'settings_B747-100.xml';

% ac = 'B727-200.xml';
% setting = 'settings_B727-200.xml';

% ac = 'F100.xml';
% setting = 'settings_F100.xml';

% ac = 'BWB.xml';
% setting = 'settings_BWB.xml';

% ac = 'BWB150.xml';
% setting = 'settings_BWB150.xml';

% ac = 'BWB400.xml';
% setting = 'settings_BWB400.xml';

% ac = 'BWB250.xml';
% setting = 'settings_BWB250.xml';

% ac = 'BWB150NMM.xml';
% setting = 'settings_BWB150NMM.xml';

% ac = 'BWB150WMM.xml';
% setting = 'settings_BWB150WMM.xml';

% ac = 'BWB400NMM.xml';
% setting = 'settings_BWB400NMM.xml';

% ac = 'BWB400WMM.xml';
% setting = 'settings_BWB400WMM.xml';

% ac = 'BWB Multi.xml';
% setting = 'BWB Multi settings.xml';

% ac = 'G650.xml';
% setting = 'settings_G650.xml';

% ac = 'Learjet45.xml';
% setting = 'settings_Learjet45.xml';

% ac = 'Falcon20.xml';
% setting = 'settings_Falcon20.xml';

% ac = 'Falcon7X.xml';
% setting = 'settings_Falcon7X.xml';

% ac = 'DUUC.xml';
% setting = 'settings_DUUC.xml';

% ac = 'ATR72-600mh.xml';
% setting = 'settings_ATR72-600mh.xml';

% ac = 'ATR72-600_Novair.xml';
% setting = 'settings_ATR72-600_Novair.xml';

% ac = 'Iron.xml';
% setting = 'settings_Iron.xml';

% ac = 'Phenom300.xml';
% setting = 'settings_Phenom300.xml';

% ac = 'ConceptHS1.xml';
% setting = 'settings_ConceptHS1.xml';

% ac = 'ParsifalSD320.xml';
% setting = 'settings_ParsifalBoxWing.xml';
% 
% ac = 'ConceptHS3.xml';
% setting = 'settings_ConceptHS3.xml';

% ac = 'ConceptLS1.xml';
% setting = 'settings_ConceptLS1.xml';

% ac = 'ConceptLS2.xml';
% setting = 'settings_ConceptLS2.xml';

% ac = 'ConceptBoostedTurbofan2.xml';
% setting = 'settings_ConceptBoostedTurbofan2.xml';

% ac = 'F50.xml';
% setting = 'settings_F50.xml';


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%novair
% ac = 'A320-200NovAir.xml';
% setting = 'settings_A320-200NovAir.xml';

% ac = 'NovairConceptBoostedTurbofan.xml';
% setting = 'settings_NovairConceptBoostedTurbofan.xml';
% 
% ac = 'NovairConceptHS2.xml';
% setting = 'settings_NovairConceptHS2.xml';

ac = 'NovairConceptHS3.xml';
setting = 'settings_NovairConceptHS3.xml';

delete(ac)
delete(setting)
cd('./CleanInputFiles')
copyfile(ac,'../')
copyfile(setting,'../')
cd('../')
% movefile(Setting,'settings.xml')

Initiator(ac,'--showFigures')