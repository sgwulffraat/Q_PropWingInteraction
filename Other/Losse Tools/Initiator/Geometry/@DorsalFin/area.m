function planf = area(obj)
verticalTail = obj.Aircraft.findPart('VerticalTail');

RootLengthFraction = obj.Controller.getSetting('DorsalFinRootLengthFraction');
SpanFraction = obj.Controller.getSetting('DorsalFinSpanFraction');
rootLength = RootLengthFraction*verticalTail.RootChord;

planf = 0.5*rootLength*SpanFraction*verticalTail.Span;

end