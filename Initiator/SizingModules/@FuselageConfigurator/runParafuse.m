function runParafuse(obj)

persistent paraFuseCompleted
if isempty(paraFuseCompleted)
    paraFuseCompleted = false;
end

parafuseRunning = false;

inputData.arguments = struct.empty;
    function addInput(key, value)
        idx = length(inputData.arguments) + 1;
        inputData.arguments(idx).key = ['initiator_data.' key];
        if isnumeric(value)
            inputData.arguments(idx).value = value;
            inputData.arguments(idx).type = 'float';
        else
            if ~ischar(value)
                value = num2str(value);
            end
            inputData.arguments(idx).value = value;
            inputData.arguments(idx).type = 'str';
        end
    end

keyValueString = '';
    function addKey(str)
        if ~isempty(keyValueString)
            keyValueString = [keyValueString '&'];
        end
        keyValueString = [keyValueString 'key=' str];
    end

if ~paraFuseCompleted
    
    % Get request to test if parafuse is running
    parafuseHost = obj.Controller.getSetting('ParafuseHost');
    uri = matlab.net.URI(parafuseHost);
    getRequest = matlab.net.http.RequestMessage('get');
    
    % send get request, if fails, start parafuse
    try
        getRequest.send(uri);
        parafuseRunning = true;
    catch
        cmd = [obj.Controller.getSetting('PythonBin') ' ' obj.Controller.getSetting('ParafusePath') ' &'];
        jsystem(cmd);
    end
    
    % add data to input data structure
    addInput('aircraft_name', obj.Aircraft.Name);
    addInput('pax', obj.Aircraft.Requirements.Pax);
    
    fuselage = obj.Aircraft.findPart('Fuselage');
    addInput('percentage_first', fuselage.Cabins{1}.ClassDistribution(1));
    addInput('percentage_business', fuselage.Cabins{1}.ClassDistribution(2));
    addInput('percentage_premium_economy', fuselage.Cabins{1}.ClassDistribution(3));
    
    addInput('cargo_type', obj.ModuleInput.cargoType);
    addInput('uld_type', obj.ModuleInput.uldType);
    addInput('cross_section_shape', obj.ModuleInput.crossSectionShape);
    
    addInput('number_of_seats_abreast', sum(fuselage.Cabins{1}.Classes.EC.seatingArr));
    
    classes = {'FC','BC','ECP','EC'};
    inputNames = {'first', 'business', 'premium', 'economy'};
    for i = 1:length(classes)
        cls = classes{i};
        name = inputNames{i};
        if isfield(fuselage.Cabins{1}.Classes, cls)
            addInput(['seat_pitch_' name], fuselage.Cabins{1}.Classes.(cls).seatingDim(3));
            addInput(['cushion_width_' name], ...
                fuselage.Cabins{1}.Classes.(cls).seatingDim(1) - fuselage.Cabins{1}.Classes.(cls).seatingDim(2))
            addInput(['cushion_length_' name], ...
                fuselage.Cabins{1}.Classes.(cls).seatingDim(1) - fuselage.Cabins{1}.Classes.(cls).seatingDim(2))
            addInput(['seatback_length_' name], fuselage.Cabins{1}.Classes.(cls).seatingDim(4));
            addInput(['armrest_width_' name], fuselage.Cabins{1}.Classes.(cls).seatingDim(2));
        end
    end
    
    % settings
    widths = obj.Controller.getSetting('aisle_widths');
    addInput('aisle_width', widths(end));
    addInput('aisle_height', obj.Controller.getSetting('AisleHeight'));
    
    addInput('design_approach', obj.Controller.getSetting('DesignMethod'));
    
    lavatoryPax = obj.Controller.getSetting('lavatory_per_passenger');
    addInput('pax_per_lavatory_first', ceil(1/lavatoryPax(1)));
    addInput('pax_per_lavatory_business', ceil(1/lavatoryPax(2)));
    addInput('pax_per_lavatory_premium_economy', ceil(1/lavatoryPax(3)));
    addInput('pax_per_lavatory_economy', ceil(1/lavatoryPax(4)));
    
    galleyVolume = obj.Controller.getSetting('GalleyVolume');
    addInput('galley_vol_per_pax_first', galleyVolume(1))
    addInput('galley_vol_per_pax_business', galleyVolume(2))
    addInput('galley_vol_per_pax_premium_economy', galleyVolume(3))
    addInput('galley_vol_per_pax_economy', galleyVolume(4))
    
    addInput('container_clearance', obj.Controller.getSetting('CargobayMargin'));
    
    if ~parafuseRunning
        disp('Waiting for Parafuse to start...');
        while ~parafuseRunning
            try
                response = getRequest.send(uri);
                if response.Body.Data == "Welcome to the RESTful ParaPy Server!"
                    parafuseRunning = true;
                end
            catch
                pause(0.2);
            end
        end
    end
    
    % append path to URI
    uri.Path = 'instances/parafuse/slots';
    
    % no not convert response since the response is not valid JSON (empty)
    options = matlab.net.http.HTTPOptions('ConvertResponse',false);
    
    % create PUT request
    putHeader = matlab.net.http.HeaderField('Content-Type','application/json');
    putBody = matlab.net.http.MessageBody(inputData);
    putRequest = matlab.net.http.RequestMessage('put',putHeader,putBody);
    
    try
        response = putRequest.send(uri,options);
    catch
        error('Parafuse does not respond.');
    end
    
    if ~response.Completed
        warning('Something went wrong in Parafuse: %s', response.Body.Data);
    end
    
    addKey('fuselage_initiator.fuselage_fractions');
    addKey('fuselage_initiator.nose_shape');
    addKey('fuselage_initiator.tail_shape');
    addKey('fuselage_initiator.sections_initiator');
    addKey('fuselage_initiator.fuselage_length');
    addKey('fuselage_initiator.rails.nose_cone_rails.l_n');
    addKey('fuselage_initiator.rails.tail_cone_rails.l_t');
    addKey('fuselage_initiator.main_cross_section.max_half_width');
    addKey('fuselage_initiator.main_cross_section.max_height');
    addKey('fuselage_initiator.main_cross_section.floor[0].end.y');
    addKey('fuselage_initiator.fuselage_interior.cabin_windows.windows.quantify');
    addKey('fuselage_initiator.fuselage_interior.nose_cone_interior.floor[0].faces[0].area');
    addKey('fuselage_initiator.fuselage_interior.cabin_interior.floor[0].area');
    addKey('fuselage_initiator.fuselage_interior.tail_cone_interior.floor[0].faces[0].area');
    
    % create output request
    postHeader = matlab.net.http.HeaderField('Content-Type','application/x-www-form-urlencoded');
    postBody = matlab.net.http.MessageBody(keyValueString);
    postRequest = matlab.net.http.RequestMessage('post',postHeader,postBody);
    
    try
        response = postRequest.send(uri);
        rData = response.Body.Data;
    catch
        error('Something went wrong in the POST method, check Parafuse console.');
    end
    
    % write output (Source: Thais Smeets, probably not correct)
    results.Container = obj.ModuleInput.uldType;
    
    results.FuselageFractions = rData.fuselage_initiator_fuselage_fractions;
    results.NoseShape = rData.fuselage_initiator_nose_shape;
    results.TailShape = rData.fuselage_initiator_tail_shape;
    
    FW1 = rData.fuselage_initiator_sections_initiator{1};
    a1 = rData.fuselage_initiator_sections_initiator{2};
    a2 = rData.fuselage_initiator_sections_initiator{3};
    a3 = rData.fuselage_initiator_sections_initiator{4};
    h1 = rData.fuselage_initiator_sections_initiator{5};
    h2 = rData.fuselage_initiator_sections_initiator{6};
    h3 = rData.fuselage_initiator_sections_initiator{7};
    r1 = rData.fuselage_initiator_sections_initiator{8};
    r1ycenter = rData.fuselage_initiator_sections_initiator{9};
    r1zcenter = rData.fuselage_initiator_sections_initiator{10};
    r2 = rData.fuselage_initiator_sections_initiator{11};
    r2ycenter = rData.fuselage_initiator_sections_initiator{12};
    r2zcenter = rData.fuselage_initiator_sections_initiator{13};
    r3 = rData.fuselage_initiator_sections_initiator{14};
    r3ycenter = rData.fuselage_initiator_sections_initiator{15};
    r3zcenter = rData.fuselage_initiator_sections_initiator{16};
    w = rData.fuselage_initiator_sections_initiator{17};
    w2 = rData.fuselage_initiator_sections_initiator{18};
    x0 = rData.fuselage_initiator_sections_initiator{19};
    
    area = (r1^2 * a1 + r2^2 * a2 + r3^2*a3 - (r3zcenter - r1zcenter)*r2ycenter)/2;
    area1 = r1^2*a1/2 - w2*(r1-h1)/2;
    area3 = r3^2*a3/2 - w*(r3 - h3)/2;
    area2 = area - area1 - area3;
    d = 2*(r2ycenter+r2);
    h = h1 + h2 + h3;
    n = length(x0);
    sections.area = area * ones(n,1);
    sections.area1 = area1 * ones(n,1);
    sections.area2 = area2 * ones(n,1);
    sections.area3 = area3 * ones(n,1);
    sections.d = d * ones(n,1);
    sections.h = h * ones(n,1);
    sections.FW1 = FW1 * ones(n,1);
    sections.a1 = a1 * ones(n,1);
    sections.a2 = a2 * ones(n,1);
    sections.a3 = a3 * ones(n,1);
    sections.h1 = h1 * ones(n,1);
    sections.h2 = h2 * ones(n,1);
    sections.h3 = h3 * ones(n,1);
    sections.r1 = r1 * ones(n,1);
    sections.r1ycenter = r1ycenter * ones(n,1);
    sections.r1zcenter = r1zcenter * ones(n,1);
    sections.r2 = r2 * ones(n,1);
    sections.r2ycenter = r2ycenter * ones(n,1);
    sections.r2zcenter = r2zcenter * ones(n,1);
    sections.r3 = r3 * ones(n,1);
    sections.r3ycenter = r3ycenter * ones(n,1);
    sections.r3zcenter = r3zcenter * ones(n,1);
    sections.w = w * ones(n,1);
    sections.w2 = w2 * ones(n,1);
    sections.x0 = x0;
    results.Sections = sections;
    
    fuselage.AftRatioWidth = obj.ModuleInput.AftRatioWidth;
    fuselage.AftRatioHeight = obj.ModuleInput.AftRatioHeight;
    fuselage.FloorOffset = obj.ModuleInput.FloorOffset;
    fuselage.Length = rData.fuselage_initiator_fuselage_length;
    fuselage.NoseLength = rData.fuselage_initiator_rails_nose_cone_rails_l_n;
    fuselage.TailLength = rData.fuselage_initiator_rails_tail_cone_rails_l_t;
    fuselage.NoseShapeFactor = obj.ModuleInput.NoseShapeFactor;
    fuselage.TailShapeFactor = obj.ModuleInput.TailShapeFactor;
    fuselage.Diameter = rData.fuselage_initiator_main_cross_section_max_half_width*2;
    fuselage.Height = rData.fuselage_initiator_main_cross_section_max_height;
    
    centerSection = [obj.ModuleInput.NoseShapeFactor ...
        1-obj.ModuleInput.TailShapeFactor fuselage.Height obj.ModuleInput.NoseDroop...
        obj.ModuleInput.UpSweep];
    centerAirfoil = obj.getCenterAirfoil(fuselage.uGridSize,fuselage.Length,-(obj.ModuleInput.DefFZ * fuselage.Height),centerSection);
    fuselage.CenterAirfoil = centerAirfoil;
    
    fuselage.Cabins{1}.FloorWidth = ones(1,4)*2*rData.fuselage_initiator_main_cross_section_floor_0__end_y;
    fuselage.Cabins{1}.Windows = 2 * rData.fuselage_initiator_fuselage_interior_cabin_windows_windows_quan;
    fuselage.Cabins{1}.Position = [fuselage.NoseLength,0,0];
    fuselage.Cabins{1}.NumPax = obj.Aircraft.Requirements.MaxPaxInitial;
    fuselage.Cabins{1}.FloorArea = rData.fuselage_initiator_fuselage_interior_nose_cone_interior_floor_0 + rData.fuselage_initiator_fuselage_interior_tail_cone_interior_floor_0 + rData.fuselage_initiator_fuselage_interior_cabin_interior_floor_0__ar;
    fuselage.CabinHeight = obj.ModuleInput.CabinHeight;
    fuselage.Cabins{1}.CabinHeight = obj.ModuleInput.CabinHeight;
    
    fuseClasses = fieldnames(fuselage.Cabins{1}.Classes);
    for i = 1:length(fuseClasses)
        cls = fuseClasses{i};
        ind = find(ismember(classes, cls));
        fuselage.Cabins{1}.Classes.(cls).Aisle = obj.ModuleInput.AisleWidth(ind);
        fuselage.Cabins{1}.Classes.(cls).A_gall_pPax = obj.ModuleInput.AreaGPP(ind);
        fuselage.Cabins{1}.Classes.(cls).Pax_pLav = obj.ModuleInput.PaxpLav(ind);
    end
    
    obj.Results = results;
end

end

