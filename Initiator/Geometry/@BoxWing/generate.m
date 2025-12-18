function generate(obj)
%GETGEOMETRY Generates BoxWing geometry by connecting two wings

% Set positions
obj.FrontWing.Position = obj.Position;
obj.RearWing.Position = obj.WingDistance+obj.Position;

maxSpan = obj.Span;
if obj.SpanRatio < 1
    spanFront = maxSpan;
    spanRear = spanFront/obj.SpanRatio;
else
    spanRear = maxSpan;
    spanFront = spanRear*obj.SpanRatio;
end

obj.FrontWing.Span = spanFront;
obj.RearWing.Span = spanRear;
obj.Area = obj.FrontWing.Area + obj.RearWing.Area;

% Itterate until desired span is reached
deviation = inf;
nIter = 0;
while (abs(deviation) > 0.001) && (nIter < 100)
    
    nIter = nIter + 1;
    obj.Connector = Connector(strcat(obj.Name,'-Connector'),obj.Controller);
    obj.Connector.Shape = obj.ConnectorShape;
    obj.Connector.FromPart = obj.FrontWing;
    obj.Connector.ToPart = obj.RearWing;
    obj.Connector.SparPositions = obj.FrontWing.SparPositions(end,:);
    obj.Connector.uGrid = obj.FrontWing.uGrid;

    [XF,YF,ZF] = obj.FrontWing.getGeometry;
    [XR,YR,ZR] = obj.RearWing.getGeometry;
    [XC,YC,ZC] = obj.Connector.getGeometry;
    
    % Bring object back to [0 0 0]
    obj.X = [fliplr(XF) XC XR fliplr(XC)] - obj.Position(1);
    obj.Y = [fliplr(YF) YC YR fliplr(-YC)] - obj.Position(2);
    obj.Z = [fliplr(ZF) ZC ZR fliplr(ZC)] - obj.Position(3);
    
    currentSpan = 2*max(max(obj.Y));
    deviation = currentSpan - obj.Span;
    obj.FrontWing.Span = obj.FrontWing.Span - deviation;
    obj.RearWing.Span = obj.RearWing.Span - deviation;
    
end

% Call superclass method
generate@Part(obj);

end

