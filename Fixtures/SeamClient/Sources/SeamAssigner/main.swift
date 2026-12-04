import TestingSeam

final class Loader {
    @TestingSeam(message: "Tests only") var retries: Int = 3
}

let loader = Loader()
loader.retries = 5
print(loader.retries)
