  function run(obj)
  
  % This is the CleanCLmax module. The module is divided between the clean
  % and high lift CLmax for the wing only (CLmaxTO). This wing only CLmax
  % is corrected for fuselage effects and trim effects to obtain the
  % aircraft's CLmax.
  
  % This modules retrieves all module inputs from 'CLmaxInput.m'.
  % Here all relevant data required for this module is collected.
  
  % Module outputs are:
  % - CLmax
  % - Stall Angle

%% Harcoded Values

% Obtain Aircraft data from controller   
MainWing = obj.Aircraft.findPart('MainWing',true);
if length(MainWing) > 1
    MainWing = MainWing(1);
end
if isa(MainWing{1},'BoxWing')
    MainWing = {MainWing{1}.FrontWing MainWing{1}.RearWing};
end

 AFdata_main  = [0.8945    0.0167
        0.8818    0.0193
        0.8712    0.0208
        0.8590    0.0226
        0.8451    0.0246
        0.8291    0.0269
        0.8111    0.0295
        0.7923    0.0322
        0.7744    0.0347
        0.7581    0.0371
        0.7431    0.0392
        0.7293    0.0411
        0.7164    0.0429
        0.7042    0.0446
        0.6924    0.0462
        0.6810    0.0478
        0.6700    0.0493
        0.6594    0.0507
        0.6490    0.0520
        0.6390    0.0533
        0.6290    0.0545
        0.6192    0.0556
        0.6096    0.0568
        0.6001    0.0579
        0.5907    0.0589
        0.5814    0.0599
        0.5722    0.0608
        0.5631    0.0617
        0.5542    0.0626
        0.5454    0.0634
        0.5366    0.0641
        0.5278    0.0648
        0.5191    0.0655
        0.5104    0.0661
        0.5018    0.0667
        0.4932    0.0673
        0.4846    0.0678
        0.4761    0.0682
        0.4676    0.0686
        0.4591    0.0690
        0.4506    0.0693
        0.4422    0.0696
        0.4337    0.0698
        0.4253    0.0700
        0.4170    0.0702
        0.4086    0.0703
        0.4003    0.0703
        0.3919    0.0704
        0.3834    0.0703
        0.3750    0.0703
        0.3665    0.0701
        0.3580    0.0700
        0.3496    0.0698
        0.3410    0.0695
        0.3325    0.0693
        0.3239    0.0689
        0.3153    0.0686
        0.3066    0.0682
        0.2979    0.0677
        0.2892    0.0672
        0.2804    0.0667
        0.2717    0.0661
        0.2628    0.0655
        0.2540    0.0649
        0.2451    0.0642
        0.2362    0.0634
        0.2273    0.0627
        0.2183    0.0619
        0.2093    0.0610
        0.2004    0.0601
        0.1915    0.0592
        0.1826    0.0583
        0.1738    0.0573
        0.1651    0.0563
        0.1565    0.0553
        0.1481    0.0542
        0.1398    0.0531
        0.1317    0.0520
        0.1238    0.0509
        0.1161    0.0498
        0.1086    0.0486
        0.1013    0.0474
        0.0942    0.0462
        0.0874    0.0449
        0.0807    0.0436
        0.0743    0.0422
        0.0681    0.0409
        0.0621    0.0394
        0.0563    0.0379
        0.0508    0.0364
        0.0455    0.0348
        0.0404    0.0331
        0.0355    0.0313
        0.0308    0.0295
        0.0264    0.0275
        0.0223    0.0255
        0.0184    0.0234
        0.0148    0.0211
        0.0115    0.0187
        0.0085    0.0162
        0.0058    0.0135
        0.0036    0.0106
        0.0018    0.0076
        0.0006    0.0044
        0.0001    0.0012
        0.0003   -0.0021
        0.0013   -0.0051
        0.0030   -0.0077
        0.0050   -0.0101
        0.0074   -0.0121
        0.0100   -0.0139
        0.0128   -0.0156
        0.0156   -0.0172
        0.0194   -0.0190
        0.0239   -0.0208
        0.0291   -0.0227
        0.0352   -0.0246
        0.0421   -0.0265
        0.0496   -0.0283
        0.0578   -0.0300
        0.0666   -0.0317
        0.0760   -0.0333
        0.0859   -0.0349
        0.0964   -0.0365
        0.1074   -0.0380
        0.1190   -0.0395
        0.1310   -0.0410
        0.1436   -0.0425
        0.1566   -0.0440
        0.1702   -0.0455
        0.1841   -0.0470
        0.1986   -0.0485
        0.2133   -0.0500
        0.2283   -0.0515
        0.2434   -0.0529
        0.2585   -0.0542
        0.2734   -0.0555
        0.2881   -0.0566
        0.3026   -0.0576
        0.3170   -0.0585
        0.3310   -0.0593
        0.3447   -0.0600
        0.3582   -0.0605
        0.3715   -0.0609
        0.3846   -0.0611
        0.3974   -0.0613
        0.4101   -0.0613
        0.4225   -0.0612
        0.4348   -0.0610
        0.4468   -0.0607
        0.4587   -0.0603
        0.4705   -0.0598
        0.4820   -0.0592
        0.4934   -0.0585
        0.5046   -0.0578
        0.5156   -0.0569
        0.5265   -0.0560
        0.5372   -0.0550
        0.5477   -0.0539
        0.5581   -0.0528
        0.5683   -0.0517
        0.5784   -0.0505
        0.5882   -0.0493
        0.5979   -0.0480
        0.6075   -0.0467
        0.6168   -0.0454
        0.6260   -0.0441
        0.6350   -0.0428
        0.6438   -0.0415
        0.6525   -0.0402
        0.6611   -0.0388
        0.6695   -0.0375
        0.6778   -0.0362
        0.6858   -0.0349
        0.6896   -0.0303
        0.6916   -0.0227
        0.6960   -0.0163
        0.7016   -0.0113
        0.7076   -0.0073
        0.7138   -0.0040
        0.7200   -0.0013
        0.7260    0.0010
        0.7317    0.0028
        0.7370    0.0044
        0.7418    0.0056
        0.7460    0.0066
        0.7500    0.0075
        0.7540    0.0083
        0.7578    0.0091
        0.7616    0.0098
        0.7654    0.0104
        0.7692    0.0110
        0.7728    0.0115
        0.7765    0.0120
        0.7801    0.0125
        0.7836    0.0129
        0.7871    0.0133
        0.7904    0.0136
        0.7937    0.0139
        0.7969    0.0142
        0.8000    0.0145
        0.8030    0.0147
        0.8059    0.0150
        0.8086    0.0152
        0.8113    0.0153
        0.8137    0.0155
        0.8161    0.0156
        0.8183    0.0158
        0.8203    0.0159
        0.8223    0.0160
        0.8244    0.0161
        0.8269    0.0162
        0.8310    0.0163
        0.8357    0.0165
        0.8407    0.0167
        0.8458    0.0168
        0.8510    0.0169
        0.8563    0.0170
        0.8617    0.0170
        0.8671    0.0170
        0.8726    0.0170
        0.8781    0.0170
        0.8835    0.0169
        0.8890    0.0168
        0.8945    0.0167
        ];
    
    %10 deg
    AFdata_flap  =  [   1.1770   -0.0637
        1.1705   -0.0610
        1.1631   -0.0577
        1.1548   -0.0543
        1.1460   -0.0506
        1.1370   -0.0469
        1.1277   -0.0433
        1.1186   -0.0396
        1.1093   -0.0359
        1.1000   -0.0323
        1.0911   -0.0288
        1.0827   -0.0256
        1.0749   -0.0226
        1.0671   -0.0201
        1.0590   -0.0179
        1.0505   -0.0157
        1.0418   -0.0136
        1.0330   -0.0117
        1.0240   -0.0098
        1.0150   -0.0080
        1.0060   -0.0063
        0.9969   -0.0048
        0.9880   -0.0033
        0.9791   -0.0020
        0.9703   -0.0007
        0.9616    0.0004
        0.9530    0.0014
        0.9445    0.0023
        0.9362    0.0030
        0.9278    0.0037
        0.9197    0.0042
        0.9116    0.0045
        0.9037    0.0047
        0.8959    0.0048
        0.8881    0.0045
        0.8806    0.0041
        0.8734    0.0035
        0.8666    0.0027
        0.8603    0.0017
        0.8549    0.0003
        0.8500   -0.0012
        0.8460   -0.0028
        0.8427   -0.0046
        0.8402   -0.0066
        0.8384   -0.0088
        0.8372   -0.0111
        0.8370   -0.0135
        0.8377   -0.0159
        0.8390   -0.0180
        0.8413   -0.0201
        0.8442   -0.0215
        0.8483   -0.0222
        0.8533   -0.0226
        0.8593   -0.0230
        0.8661   -0.0236
        0.8735   -0.0242
        0.8811   -0.0248
        0.8889   -0.0253
        0.8966   -0.0259
        0.9044   -0.0266
        0.9123   -0.0271
        0.9200   -0.0278
        0.9278   -0.0284
        0.9355   -0.0290
        0.9432   -0.0297
        0.9508   -0.0303
        0.9585   -0.0310
        0.9661   -0.0318
        0.9737   -0.0325
        0.9813   -0.0331
        0.9889   -0.0339
        0.9964   -0.0347
        1.0040   -0.0355
        1.0115   -0.0363
        1.0190   -0.0372
        1.0265   -0.0381
        1.0339   -0.0390
        1.0415   -0.0400
        1.0489   -0.0409
        1.0564   -0.0420
        1.0638   -0.0430
        1.0712   -0.0441
        1.0785   -0.0452
        1.0859   -0.0463
        1.0933   -0.0475
        1.1006   -0.0487
        1.1079   -0.0499
        1.1152   -0.0512
        1.1226   -0.0525
        1.1298   -0.0539
        1.1372   -0.0553
        1.1444   -0.0568
        1.1515   -0.0582
        1.1585   -0.0597
        1.1652   -0.0612
        1.1714   -0.0625
        1.1770   -0.0637];

Fuselage =  obj.Controller.Aircraft.findPart('Fuselage');
NormalizedWingRoot = (Fuselage.Diameter/MainWing{1}.Span);
InboardFlap = [NormalizedWingRoot + 0.1  NormalizedWingRoot + 0.35]; 
OutboardFlap= [NormalizedWingRoot + 0.45 NormalizedWingRoot+  0.65];
FlapPosition  = [InboardFlap; OutboardFlap];



FlapGeom =  struct;
FlapGeom.FlapPosition  = FlapPosition;
FlapGeom.AFdata_FlapMain = [AFdata_main AFdata_main AFdata_main AFdata_main]; % Flap Coordinates should all have an equal amount of coordinates for  my code to work
FlapGeom.AFdata_Flap = [AFdata_flap AFdata_flap AFdata_flap AFdata_flap]; % Should be normalized with clean chord and positioned w.r.t leading edge of upstream element
FlapGeom.FlapChords = [0.34  0.34  0.34  0.34];  %  At the begin and end of every flapped wing segment.  hence, 1x4 for  a wing with inboard and outboard flap
FlapGeom.FlapDeflection = [10 10 10 10];  % Flap Deflection angles  in degrees, assumed constant over  inboard and  outboard flap
FlapGeom.HingeLocation =  [0.9 0.9]; % This is the hinge location percentage of local wing chord for the flapped  wing segments.  This quatantaty is assumed to be constant over every flap segment. This should  be the end of the shroud for a fowler flap
%% Run CLmaxInput to create Input struct used throughout the CLmax module
[Input]= obj.CLmaxInput;  
%% Clean the AVL directory
AVLDir = strcat('External',filesep,'AVL',filesep);

delete([AVLDir '*.dat']);
delete([AVLDir '*.avl']);
delete([AVLDir '*.key']);

%% Calculate tail off wing only CLmax
if  exist('FlapGeom','var') ==1  && isfield(FlapGeom,'FlapPosition') && ~isempty(FlapGeom.FlapPosition)
    RunCase = 'HighLift';
else
    RunCase = 'Clean';
    
end
RunCase = 'Clean';
            switch RunCase
                case 'Clean'
                    % Calculate Clean Tail Off CLmax
                    [CLmaxTO,AstallTO] = CleanCLmaxTailOff(obj,Input);
                case  'HighLift'
                    % Calculate High Lift Tail Off CLmax
                    [CLmaxTO,AstallTO] = HighLiftCLmaxTailOff(obj,Input,FlapGeom);
                otherwise
            end               
%% Correct for  Fuselage effects
[CLmax_wf] = obj.FuselageCorrection(Input,CLmaxTO);

%% Determine Trim CL
CLmax = CLmax_wf - 0.15;

%% Write module results
obj.Results.CLmax =CLmax;
obj.Results.StallAngle = AstallTO;
run@AnalysisModule(obj);
 end
 
 


