function productionCost(obj)
%This function calculates the production cost
%   NRC is calculated using Roskam, whereas RC is calculated using Beltramo
%   method and based on initial list price obtained from regression.

%% Load some data for variables
UserSettings = obj.DataSets.UserSettings;           %Load the user settings
Manufacturer = obj.DataSets.Manufacturer;           %Load manufacturing data       
ac_name = obj.Aircraft.Name;                        %Aircraft name in char format
format = obj.DataSets.UserSettings.PlotFormat;      %Plot format

%Determine range of Q
Qmax = UserSettings.QuantityProduce;                %Maximum quanitity evaluated in life cycle
Qrange = 1:1:Qmax;                                  %Array of all Quantities evaluated

%% Determine initial NRC
[NRC] = roskamNRC(obj);                             %Determine NRC using Roskam
obj.Results.Production.NRCprogram = NRC;            %Save NRC cost of the program

%% TOP-DOWN APPROACH

%Caluculate RC for given Q
Q = UserSettings.QuantityProduce;
LPtd = obj.Results.Regression.ListPriceOverall;
UCtd = LPtd * (1 - UserSettings.DiscountRate - UserSettings.EarningsRate);    %Total cost of the aircraft
RCtd = UCtd - (obj.Results.Production.NRCprogram/Q) * (1+UserSettings.InterestRate)^(Q/UserSettings.ProductionRate);
AEPtd = RCtd*(1+Manufacturer.ProfitFactorMan) + NRC / Q;

%Determine Qbe = Break-even quantity --> NPV = 0
try
    fun = @(Qbe_td) ( -1.*obj.Results.Production.NRCprogram + ...
        ((LPtd - UserSettings.DiscountRate*LPtd - RCtd)*Qbe_td) / ...
        ((1+UserSettings.InterestRate)^(Qbe_td/UserSettings.ProductionRate)) );	%Function to be solved
    Q0 = [0 2000];                                                             	%Range solution will be found in
    Qbe_td = fzero(fun,Q0);                                                     %Quantity of aircraft to get break-even
    Qbe_td = ceil(Qbe_td);                                                      %Round Qbe to higher integer
catch
    disp('No break-even quantity (Qbe) is found for top-dwon approach! Try other values for Earnings, Disount, Interest or Production Rate.')
    Qbe_td = 0;
end

% Determine NPV of the aircraft program
Qplot = Qrange;                                         %Array with quantities of aircraft we want plotted
NRCnpv = zeros(1,length(Qplot));                        
NRCnpv(1,:) = -1*NRC;                                   %Calculate NRC for calculationof NPV
RCtd_cum = -1.*Qplot.*RCtd;                             %Calculate cummulative RC using Belgramo, (Why use RCb?)
REVtd_cum = Qplot.*LPtd;                                %Calculate cummulative Revenue, (Why use original List Price and not (RC + NRC)*profit?
LPtd_npv = LPtd;                                        %Determine List Price per quantity built and sold
Dtd_cum = Qplot.*(UserSettings.DiscountRate*LPtd);      %Calculate cummulative Discount
NPVtd_cum = NRCnpv + Qplot.*(LPtd - (UserSettings.DiscountRate*LPtd) - RCtd) ./ ((1+UserSettings.InterestRate).^(Qplot/UserSettings.ProductionRate));    %Calculate cummulative NPV
if obj.DataSets.UserSettings.Plots == 1
    RCcum_plot = RCtd_cum./1e9;                             %RC in billions US$
    NRCnpv_plot = NRCnpv./1e9;                              %NRC in billions US$
    REVcum_plot = REVtd_cum./1e9;                           %Revenue in billions US$
    NPVcum_plot = NPVtd_cum./1e9;                           %Nett-present value in billions US$
    f = figure('visible','off');
    plot(Qplot,NRCnpv_plot,'r')                             %Plot NRC
    hold on
    plot(Qplot,NPVcum_plot,'Color',str2num(obj.DataSets.UserSettings.PlotColor))             %Plot Nett-present value
    plot(Qplot,zeros(length(Qplot),1),'k')    %Plot line for null NPV
    set(gca,'FontSize',16)
    title(['Break even point for ' obj.Aircraft.Name ])
    xlabel('Units sold [-]','FontSize', 18)
    ylabel(['Monetary value in Billions [' num2str(UserSettings.FiscalYear) '] US$]'],'FontSize', 18)
    axis([0 max(Qplot) -2*NRC/1e9 2*NRC/1e9])
    h = legend('NRC','NPV','Location','SouthEast');
    set(h,'FontSize',18);
    saveas(f, [pwd '/Plots/CostEstimationOutputs/Production/Break-even point for ' ac_name ' (top-down).' format]);
    %matlab2tikz([pwd '/Plots/CostEstimationOutputs/Production/Break-even point for ' ac_name ' (top-down).tikz'], 'height', '\figureheight', 'width', '\figurewidth','showinfo',false);
    hold off
end

%Save results for top-down approach
obj.Results.Production.TopDown.LPtd = LPtd;
obj.Results.Production.TopDown.RCtd = RCtd;
obj.Results.Production.TopDown.NRCtd = NRC;
obj.Results.Production.TopDown.NRCtd_ac = NRC/Q;
obj.Results.Production.TopDown.UCtd = UCtd;
obj.Results.Production.TopDown.Qbe_td = Qbe_td;
obj.Results.Production.TopDown.AEPtd = AEPtd;
obj.Results.Production.TopDown.NPVtd = NPVtd_cum(Q);

%% BOTTOM-UP APPROACH

%Calculate RC for range Q
RCbu_range = beltramoRC(obj,Qrange,0);
%find average RC for Q 
rowQ = find(Qrange(1,:) == Q);   %Do (Nm+1) since Rc couldn't handle 0, so started with 1 (difference is neglegible)
RCprogram = sum(RCbu_range(1:rowQ));               %Total RC cost of the program
RCbu = RCprogram/Q;
UCbu = RCbu + NRC/Q;
LPbu = UCbu*(1 + UserSettings.DiscountRate + UserSettings.EarningsRate);
AEPbu = RCbu*(1+Manufacturer.ProfitFactorMan) + NRC / Q;

%find quantity for which RCbu = avergage of RCrange
[dClosestRCbu, rowRCbu] = min(abs(RCbu_range - RCbu));
Qbu_average = Qrange(rowRCbu);
beltramoRC(obj, Qbu_average,1);

%Determine Qbe = Break-even quantity --> NPV = 0
try
    fun = @(Qbe_bu) ( -1.*obj.Results.Production.NRCprogram + ...
        ((LPbu - UserSettings.DiscountRate*LPbu - RCbu)*Qbe_bu) / ...
        ((1+UserSettings.InterestRate)^(Qbe_bu/UserSettings.ProductionRate)));    %Function to be solved
    Q0 = [0 2000];                          %Range solution will be found in
    Qbe_bu = fzero(fun,Q0);                    %Quantity of aircraft to get break-even
    Qbe_bu = ceil(Qbe_bu);                        %Round Qbe to higher integer
catch
    disp('No break-even quantity (Qbe) is found for bottom-up approach! Try other values for Earnings, Disount, Interest or Production Rate.')
    Qbe_bu = 0;
end

% Determine NPV of the aircraft program
Qplot = Qrange;     %Array with quantities of aircraft we want plotted
NRCnpv = zeros(1,length(Qplot));
NRCnpv(1,:) = -1*NRC;    %Calculate NRC for calculationof NPV
RCbu_cum = -1.*Qplot.*RCbu;                            %Calculate cummulative RC using Belgramo, (Why use RCb?)
REVbu_cum = Qplot.*LPbu;                             %Calculate cummulative Revenue, (Why use original List Price and not (RC + NRC)*profit?
LPbu_npv = LPbu;                                      %Determine List Price per quantity built and sold
Dbu_cum = Qplot.*(UserSettings.DiscountRate*LPbu);    %Calculate cummulative Discount
NPVbu_cum = NRCnpv + Qplot.*(LPbu - (UserSettings.DiscountRate*LPbu) - RCbu) ./ ((1+UserSettings.InterestRate).^(Qplot/UserSettings.ProductionRate));    %Calculate cummulative NPV
if obj.DataSets.UserSettings.Plots == 1
    RCcum_plot = RCbu_cum./1e9;                %RC in billions US$
    NRCnpv_plot = NRCnpv./1e9;              %NRC in billions US$
    REVcum_plot = REVbu_cum./1e9;              %Revenue in billions US$
    NPVcum_plot = NPVbu_cum./1e9;              %Nett-present value in billions US$
    f = figure('visible','off');
    plot(Qplot,NRCnpv_plot,'r')             %Plot NRC
    hold on
    plot(Qplot,NPVcum_plot,'Color',str2num(obj.DataSets.UserSettings.PlotColor))             %Plot Nett-present value
    plot(Qplot,zeros(length(Qplot),1),'k')    %Plot line for null NPV
    title(['Break even point for ' obj.Aircraft.Name ])
    set(gca,'FontSize',16)
    xlabel('Units sold [-]','FontSize', 18)
    ylabel(['Monetary value in Billions [' num2str(UserSettings.FiscalYear) '] US$]'],'FontSize', 18)
    axis([0 max(Qplot) -2*NRC/1e9 2*NRC/1e9])
    h = legend('NRC','NPV','Location','SouthEast');
    set(h,'FontSize',18);
    saveas(f, [pwd '/Plots/CostEstimationOutputs/Production/Break-even point for ' ac_name ' (bottom-up).' format]);
    %matlab2tikz([pwd '/Plots/CostEstimationOutputs/Production/Break-even point for ' ac_name ' (bottom-up).tikz'], 'height', '\figureheight', 'width', '\figurewidth','showinfo',false);
    hold off
end

%Save results for bottom-up approach
obj.Results.Production.BottomUp.LPbu = LPbu;
obj.Results.Production.BottomUp.RCbu = RCbu;
obj.Results.Production.BottomUp.NRCbu = NRC;
obj.Results.Production.BottomUp.NRCbu_ac = NRC/Q;
obj.Results.Production.BottomUp.UCbu = UCbu;
obj.Results.Production.BottomUp.Qbe_bu = Qbe_bu;
obj.Results.Production.BottomUp.AEPbu = AEPbu;
obj.Results.Production.BottomUp.NPVbu = NPVbu_cum(Q);

%% Determine Qtarget 
%Find target unit = Qtarget
try %If lines for RC don't meet no Qtarget is found.
    fun = @(Qtarget) UCtd - (obj.Results.Production.NRCprogram/Qtarget) * ...
        (1+UserSettings.InterestRate)^(Qtarget/UserSettings.ProductionRate) - beltramoRC(obj, Qtarget,0); %function to solve
    x0 = [1 1000];                                  %range for fzero function
    Qtarget = fzero(fun,x0);                        %solve for Qtarget
    Qtarget = ceil(Qtarget);
catch %if no value is fount set Qtarget to 1
    disp('No target quantity (Qtarget) is found! Try other values for Earnings, Disount, Interest or Production Rate.')
    Qtarget = 1;                                    %Round Qtarget to higher integer
end
obj.Results.Production.Qtarget = Qtarget;

%Make graph of RCs
if obj.DataSets.UserSettings.Plots == 1
    %Determine range of RC for top-down
    RCtd_range = UCtd - (obj.Results.Production.NRCprogram./Qrange) .* (1+UserSettings.InterestRate).^(Qrange./UserSettings.ProductionRate);
    RCtd_plot = RCtd_range./1e6;                 %Rewrite target RC to have it in millions US$
    RCbu_plot = RCbu_range./1e6;                                %Rewrite RC using Beltramo method to have it in million US$
    f = figure('visible', 'off');                       %Declare figure, don't pop-up, only save to folder
    plot(Qrange,RCtd_plot, 'Color',str2num(obj.DataSets.UserSettings.PlotColor))   %Plot target RC as a function of quantity built
    hold on
    plot(Qrange,RCbu_plot,'r')                                %Plot RC using Beltramo as a function of quantity built
    plot(Qrange,zeros(size(Q,1),1),'k')                      %Plot black line, to represent y = 0
    axis([0 max(Q) 0 max(RCbu_plot)])                    %Set axis limts
    title(['RC based on LP vs. RC according to Beltramo (' ac_name ')'])  %Set title of the graph
    xlabel('Number of aircraft built [-]','FontSize', 18)              %Set name of x-axis
    ylabel(['RC in Millions [' num2str(UserSettings.FiscalYear) '] US$]'],'FontSize', 18)                %Set name of y-axis
    h = legend('RC top-down','RC bottom-up','Location', 'NorthEast');   %Make legend
    set(h,'FontSize',18);
    saveas(f, [pwd '/Plots/CostEstimationOutputs/Production/Target RC vs RC by Beltramo for ' ac_name '.' format]);  %Save figure to folder
    %matlab2tikz([pwd '/Plots/CostEstimationOutputs/Production/Target RC vs RC by Beltramo for ' ac_name '.tikz'], 'height', '\figureheight', 'width', '\figurewidth','showinfo',false);
    hold off
end

%% Determine first unit cost (Q = 1, Q = 100)
TFUC1 = beltramoRC(obj, 1, 0);                          %True first unit cost
obj.Results.Production.BottomUp.TFUC1 = TFUC1;          %save it
TFUC100 = beltramoRC(obj, 100, 0);                      %First unit cost often denoted as 100th aircraft build, hence calculated
obj.Results.Production.BottomUp.TFUC100 = TFUC100;      %and saved


%% Save data if sensitivity analysis is desired
if obj.DataSets.UserSettings.Sensitivity == 1
    Step = obj.DataSets.Sensitivity.Step;
    obj.Results.Sensitivity.Qtarget_sens(Step,1) = Qtarget;         %Sensitivity value for Qtarget
    obj.Results.Sensitivity.Qbe_td_sens(Step,1) = Qbe_td;           %Sensitivity value for Qbe top-down
    obj.Results.Sensitivity.Qbe_bu_sens(Step,1) = Qbe_bu;           %Sensitivity value for Qbe bottom-up
    obj.Results.Sensitivity.NRC_sens(Step,1) = NRC;                 %Sensitivity value for NRC
    obj.Results.Sensitivity.RC_td_sens(Step,1) = RCtd;              %Sensitivity value for RC top-down
    obj.Results.Sensitivity.RC_bu_sens(Step,1) = RCbu;              %Sensitivity value for RC bottom-up
    obj.Results.Sensitivity.LP_td_sens(Step,1) = LPtd;              %Sensitivity value for LP top-down
    obj.Results.Sensitivity.LP_bu_sens(Step,1) = LPbu;              %Sensitivity value for LP bottom-up
    obj.Results.Sensitivity.NPV_td_sens(Step,1) = NPVtd_cum(end);   %Sensitivity value for NPV top-down
    obj.Results.Sensitivity.NPV_bu_sens(Step,1) = NPVbu_cum(end);   %Sensitivity value for NPV bottom-up
end

%% Plot NRC and RC

if obj.DataSets.UserSettings.Plots == 1
    
    %Pie chart of NRC
    NRC = obj.Results.Production.NRC.NRCtotal;              %Total NRC
    PercCaed_r = obj.Results.Production.NRC.Caed_r/NRC;     %Percentage of Airframe Engineering and Design cost in design phase    
    PercCdst_r = obj.Results.Production.NRC.Cdst_r/NRC;     %Percentage of Development Support and Testing cost in design phase    
    PercCea_r = obj.Results.Production.NRC.Cea_r/NRC;       %Percentage of Engines and Avionics cost in design phase    
    PercCman_r = obj.Results.Production.NRC.Cman_r/NRC;     %Percentage of Manufacturing of Flight Test Aircraft cost in design phase    
    PercCmat_r = obj.Results.Production.NRC.Cmat_r/NRC;     %Percentage of Material cost in design phase    
    PercCtool_r = obj.Results.Production.NRC.Ctool_r/NRC;   %Percentage of Tooling cost in design phase    
    PercCqc_r = obj.Results.Production.NRC.Cqc_r/NRC;       %Percentage of Quality Control cost in design phase    
    PercCfto_r = obj.Results.Production.NRC.Cfto_r/NRC;     %Percentage of Flight Test Operation cost in design phase    
    PercCtsf_r = obj.Results.Production.NRC.Ctsf_r/NRC;     %Percentage of Test Facilities cost in design phase    
    PercCpro_r = obj.Results.Production.NRC.Cpro_r/NRC;     %Percentage of Profit cost in design phase    
    PercCfin_r = obj.Results.Production.NRC.Cfin_r/NRC;     %Percentage of Financing cost in design phase    
    ac_name = obj.Aircraft.Name;                            %Aircraft name
    f = figure('visible', 'off');
    pie([PercCaed_r PercCdst_r PercCea_r PercCman_r PercCmat_r PercCtool_r PercCqc_r PercCfto_r PercCtsf_r PercCpro_r PercCfin_r]);
        hText = findobj(f,'Type','text');
        str = {'';'';'';'';'';'';'';'';'';'';''};
        set(hText,{'String'},str);
    legend(['Airframe Eng. & Design (' sprintf('%4.0f',obj.Results.Production.NRC.Caed_r/1e6) ')'], ...
        ['Develop, Support & Testing (' sprintf('%4.0f',obj.Results.Production.NRC.Cdst_r/1e6) ')'], ...
        ['Engines & Avionics (' sprintf('%4.0f',obj.Results.Production.NRC.Cea_r/1e6) ')'], ...
        ['Manhours (' sprintf('%4.0f',obj.Results.Production.NRC.Cman_r/1e6) ')'], ...
        ['Materials (' sprintf('%4.0f',obj.Results.Production.NRC.Cmat_r/1e6) ')'], ...
        ['Toolings (' sprintf('%4.0f',obj.Results.Production.NRC.Ctool_r/1e6) ')'], ...
        ['Quality Control (' sprintf('%4.0f',obj.Results.Production.NRC.Cqc_r/1e6) ')'], ...
        ['Flight Test Operations (' sprintf('%4.0f',obj.Results.Production.NRC.Cfto_r/1e6) ')'], ...
        ['Test & Simulation facilities (' sprintf('%4.0f',obj.Results.Production.NRC.Ctsf_r/1e6) ')'], ...
        ['Cost of profit (' sprintf('%4.0f',obj.Results.Production.NRC.Cpro_r/1e6) ')'], ...
        ['Program finance (' sprintf('%4.0f',obj.Results.Production.NRC.Cfin_r/1e6) ')'], ...
        'Location','EastOutside')
    saveas(f, [pwd '/Plots/CostEstimationOutputs/Production/Pie chart Non-recurring production cost aircraft ' ac_name '.' format]);
    
    %Pie chart of RC 
    RC = obj.Results.Production.BottomUp.RC.RCtotal;                     %Total RC
    PercWing = obj.Results.Production.BottomUp.RC.Cwing/RC;              %Percentage of Wing cost for production phase
    PercEmpennage = obj.Results.Production.BottomUp.RC.Cempennage/RC;    %Percentage of Empennage cost for production phase (includes Canard)
    PercFuselage = obj.Results.Production.BottomUp.RC.Cfuselage/RC;      %Percentage of Fuselage cost for production phase
    PercGear = obj.Results.Production.BottomUp.RC.Cgear/RC;              %Percentage of Landing Gear cost for production phase
    PercNacProp = (obj.Results.Production.BottomUp.RC.Cnacelle + obj.Results.Production.BottomUp.RC.Cprop + ...
        obj.Results.Production.BottomUp.RC.Ce)/RC;                       %Percentage of Engine cost for production phase
    PercFlc = obj.Results.Production.BottomUp.RC.Cflc/RC;                %Percentage of Flight Control cost for production phase
    PercHyd = obj.Results.Production.BottomUp.RC.Chyd/RC;                %Percentage of Hydraulics cost for production phase
    PercElec = obj.Results.Production.BottomUp.RC.Celec/RC;              %Percentage of Electrical Systems cost for production phase
    PercPneu = obj.Results.Production.BottomUp.RC.Cpneu/RC;              %Percentage of Pneumatics cost for production phase
    PercAirco = obj.Results.Production.BottomUp.RC.Cairco/RC;            %Percentage of Airconditioning cost for production phase
    PercIce = obj.Results.Production.BottomUp.RC.Cice/RC;                %Percentage of Anti Icing System cost for production phase
    PercApu = obj.Results.Production.BottomUp.RC.Capu/RC;                %Percentage of APU cost for production phase
    PercFurn = obj.Results.Production.BottomUp.RC.Cfurn/RC;              %Percentage of Furnishing cost for production phase
    PercInstr = obj.Results.Production.BottomUp.RC.Cinstr/RC;            %Percentage of Instruments cost for production phase
    PercAv = obj.Results.Production.BottomUp.RC.Cav/RC;                  %Percentage of Avionics cost for production phase
    PercLoadHand = obj.Results.Production.BottomUp.RC.Cload_hand/RC;     %Percentage of Load Handling cost for production phase
    PercAssy = obj.Results.Production.BottomUp.RC.Cassembly/RC;          %Percentage of Assembly cost for production phase
    ac_name = obj.Aircraft.Name;
    h = figure('visible', 'off');
    pie([PercWing PercEmpennage PercFuselage PercGear PercNacProp PercFlc ...
        PercHyd PercElec PercPneu PercAirco PercIce PercApu PercFurn PercInstr ...
        PercAv PercLoadHand PercAssy]);
        hText = findobj(h,'Type','text');
        str = {'';'';'';'';'';'';'';'';'';'';'';'';'';'';'';'';''};
        set(hText,{'String'},str);
    title(['Break down of RC for ' obj.Aircraft.Name])
    legend(['Wing (' sprintf('%4.2f',obj.Results.Production.BottomUp.RC.Cwing/1e6) ')'], ...
        ['Empennage (' sprintf('%4.2f',obj.Results.Production.BottomUp.RC.Cempennage/1e6) ')'], ...
        ['Fuselage (' sprintf('%4.2f',obj.Results.Production.BottomUp.RC.Cfuselage/1e6) ')'], ...
        ['Landing gear (' sprintf('%4.2f',obj.Results.Production.BottomUp.RC.Cgear/1e6) ')'], ...
        ['Engine (' sprintf('%4.2f',(obj.Results.Production.BottomUp.RC.Cnacelle + obj.Results.Production.BottomUp.RC.Cprop + ...
        obj.Results.Production.BottomUp.RC.Ce)/1e6) ')'], ...
        ['Flightcontrols (' sprintf('%4.2f',obj.Results.Production.BottomUp.RC.Cflc/1e6) ')'], ...
        ['Hydraulics (' sprintf('%4.2f',obj.Results.Production.BottomUp.RC.Chyd/1e6) ')'], ...
        ['Electrical systems (' sprintf('%4.2f',obj.Results.Production.BottomUp.RC.Celec/1e6) ')'], ...
        ['Pneumatics (' sprintf('%4.2f',obj.Results.Production.BottomUp.RC.Cpneu/1e6) ')'], ...
        ['Airco (' sprintf('%4.2f',obj.Results.Production.BottomUp.RC.Cairco/1e6) ')'], ...
        ['Icing system (' sprintf('%4.2f',obj.Results.Production.BottomUp.RC.Cice/1e6) ')'], ...
        ['APU (' sprintf('%4.2f',obj.Results.Production.BottomUp.RC.Capu/1e6) ')'], ...
        ['Furnishing (' sprintf('%4.2f',obj.Results.Production.BottomUp.RC.Cfurn/1e6) ')'], ...
        ['Instumentation (' sprintf('%4.2f',obj.Results.Production.BottomUp.RC.Cinstr/1e6) ')'], ...
        ['Avionics (' sprintf('%4.2f',obj.Results.Production.BottomUp.RC.Cav/1e6) ')'], ...
        ['Load handling (' sprintf('%4.2f',obj.Results.Production.BottomUp.RC.Cload_hand/1e6) ')'], ...
        ['Assembling (' sprintf('%4.2f',obj.Results.Production.BottomUp.RC.Cassembly/1e6) ')'], ...
        'Location','EastOutside')
    saveas(h, [pwd '/Plots/CostEstimationOutputs/Production/Pie chart recurring production cost aircraft ' ac_name ' (bu).' format]);
    
end

end

