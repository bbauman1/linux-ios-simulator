// Which protocols its types follow: the list of names does not say it.
extension Forecast: RandomAccessCollection { public subscript(position: Int) -> Element { forecast[position] } }
