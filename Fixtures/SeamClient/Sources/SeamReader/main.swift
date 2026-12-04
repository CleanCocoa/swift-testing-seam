import TestingSeam

final class Loader {
    @TestingSeam var retries: Int = 3
    @TestingSeam(message: "Tests only") var name: String

    init(name: String) {
        self._name = name
    }
}

let loader = Loader(name: "feed")
print(loader.retries, loader.name)
